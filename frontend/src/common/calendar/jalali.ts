//-- copyright
// OpenProject is an open source project management software.
// Copyright (C) the OpenProject GmbH
//
// This program is free software; you can redistribute it and/or
// modify it under the terms of the GNU General Public License version 3.
//
// OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
// Copyright (C) 2006-2013 Jean-Philippe Lang
// Copyright (C) 2010-2013 the ChiliProject Team
//
// This program is free software; you can redistribute it and/or
// modify it under the terms of the GNU General Public License
// as published by the Free Software Foundation; either version 2
// of the License, or (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.
//
// See COPYRIGHT and LICENSE files for more details.
//++

import { jalaaliMonthLength, toGregorian, toJalaali } from 'jalaali-js';
import type { Moment } from 'moment';

// Dates are Gregorian in the whole application and the API. The helpers of this module convert
// them for display and input when the user's calendar is the Jalali (Solar Hijri) calendar.

export type CalendarUnit = 'day'|'week'|'month'|'quarter'|'year';

export const JALALI_MONTHS = [
  'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
];

const MOMENT_TOKENS = /\[[^\]]*\]|LTS?|L{1,4}|l{1,4}|Y{4}|YY|M{1,4}|Mo|D{1,4}|Do|Q|gggg|GGGG|ww?|WW?|\\./g;
const ISO_DATES = /(?<!\d)([12]\d{3})-(\d{2})-(\d{2})(?!\d)/g;
const JALALI_DATES = /(?<!\d)(1[2-5]\d{2})[-/](\d{2})[-/](\d{2})(?!\d)/g;
const FIRST_GREGORIAN_YEAR = 1700;

let jalali = false;

export function useJalaliCalendar(enabled:boolean):void {
  jalali = enabled;
}

export function isJalaliCalendar():boolean {
  return jalali;
}

const pad = (value:number, length = 2) => String(value).padStart(length, '0');

interface CalendarDate { year:number, month:number, day:number }

function toCalendarDate(year:number, month:number, day:number):CalendarDate {
  const { jy, jm, jd } = toJalaali(year, month, day);
  return { year: jy, month: jm, day: jd };
}

/**
 * Builds a local date from the parts of a Jalali date. The month index counts from zero and may, like
 * the day, exceed its range.
 */
export function jalaliToDate(year:number, monthIndex:number, day = 1):Date {
  const actualYear = year + Math.floor(monthIndex / 12);
  const month = ((monthIndex % 12) + 12) % 12;
  const { gy, gm, gd } = toGregorian(actualYear, month + 1, 1);
  return new Date(gy, gm - 1, gd + day - 1);
}

export function jalaliParts(date:Date):CalendarDate {
  return toCalendarDate(date.getFullYear(), date.getMonth() + 1, date.getDate());
}

function partsOf(date:Moment):CalendarDate {
  return toCalendarDate(date.year(), date.month() + 1, date.date());
}

function dayOfYear({ month, day }:CalendarDate):number {
  return (month - 1) * 31 - Math.max(month - 7, 0) + day;
}

/** The week of the Jalali year, where weeks start on Saturday and the first one includes Farvardin 1. */
export function jalaliWeek(date:Date):number {
  const offset = dayOfYear(jalaliParts(date)) - 1;
  const weekday = (date.getDay() + 1) % 7;
  const newYearWeekday = (((weekday - offset) % 7) + 7) % 7;
  return Math.floor((offset + newYearWeekday) / 7) + 1;
}

/** Formats a date with moment tokens in the calendar of the user. */
export function formatInCalendar(date:Moment, format:string):string {
  if (!jalali || !date.isValid()) return date.format(format);

  const parts = partsOf(date);
  const { year, month, day } = parts;
  const values:Record<string, () => string> = {
    YYYY: () => pad(year, 4),
    gggg: () => pad(year, 4),
    GGGG: () => pad(year, 4),
    YY: () => pad(year % 100),
    MMMM: () => JALALI_MONTHS[month - 1],
    MMM: () => JALALI_MONTHS[month - 1],
    MM: () => pad(month),
    M: () => String(month),
    DDDD: () => pad(dayOfYear(parts), 3),
    DDD: () => String(dayOfYear(parts)),
    DD: () => pad(day),
    D: () => String(day),
    Q: () => String(Math.ceil(month / 3)),
    ww: () => pad(jalaliWeek(date.toDate())),
    WW: () => pad(jalaliWeek(date.toDate())),
    w: () => String(jalaliWeek(date.toDate())),
    W: () => String(jalaliWeek(date.toDate())),
  };

  const resolved = expandLocalizedTokens(dayFirst(format))
    .replace(MOMENT_TOKENS, (token) => (values[token] ? `[${values[token]()}]` : token));

  return date.format(resolved);
}

// Persian has no month-first format like `MMM DD, YYYY`
function dayFirst(format:string):string {
  return format.replace(/(MMMM?) DD?, YYYY/, 'D $1 YYYY');
}

function expandLocalizedTokens(format:string):string {
  const localized:Record<string, string> = {
    LTS: 'HH:mm:ss',
    LT: 'HH:mm',
    L: 'YYYY/MM/DD',
    LL: 'D MMMM YYYY',
    LLL: 'D MMMM YYYY HH:mm',
    LLLL: 'dddd D MMMM YYYY HH:mm',
    l: 'YYYY/M/D',
    ll: 'D MMMM YYYY',
    lll: 'D MMMM YYYY HH:mm',
    llll: 'dddd D MMMM YYYY HH:mm',
  };

  return format.replace(MOMENT_TOKENS, (token) => localized[token] ?? token);
}

/** Splits a text into the ISO date it starts with, written in the given moment format, and the rest. */
export function parseLeadingJalaliDate(text:string, format:string):{ date:string, rest:string }|null {
  const names:string[] = [];
  const months = JALALI_MONTHS.join('|');
  const patterns:Record<string, string> = {
    YYYY: '(\\d{4})', YY: '(\\d{2})', MM: '(\\d{2})', M: '(\\d{1,2})', DD: '(\\d{2})', D: '(\\d{1,2})', MMM: `(${months})`, MMMM: `(${months})`,
  };
  const source = expandLocalizedTokens(format).replace(/Y{4}|YY|M{1,4}|DD?|[^YMD]+/g, (token) => {
    if (!patterns[token]) return token.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&');
    names.push(token);
    return patterns[token];
  });

  const match = new RegExp(`^${source}`).exec(toLatinDigits(text));
  if (!match) return null;

  const value = (letter:string) => match[names.findIndex((name) => name.startsWith(letter)) + 1];
  const month = JALALI_MONTHS.includes(value('M')) ? JALALI_MONTHS.indexOf(value('M')) + 1 : Number(value('M'));
  const year = value('Y').length === 2 ? 1400 + Number(value('Y')) : Number(value('Y'));
  const date = toISO(year, month, Number(value('D')));

  return date ? { date, rest: toLatinDigits(text).slice(match[0].length).trim() } : null;
}

function toISO(year:number, month:number, day:number):string|null {
  if (month < 1 || month > 12 || day < 1 || day > jalaaliMonthLength(year, month)) return null;

  const { gy, gm, gd } = toGregorian(year, month, day);
  return `${pad(gy, 4)}-${pad(gm)}-${pad(gd)}`;
}

function toLatinDigits(text:string):string {
  return text
    .replace(/[۰-۹]/g, (digit) => String(digit.charCodeAt(0) - 0x06f0))
    .replace(/[٠-٩]/g, (digit) => String(digit.charCodeAt(0) - 0x0660));
}

/** Replaces all ISO dates within a text with Jalali dates. */
export function isoToJalaliText(text:string):string {
  return text.replace(ISO_DATES, (match, year:string, month:string, day:string) => {
    if (Number(year) < FIRST_GREGORIAN_YEAR) return match;

    const parts = toCalendarDate(Number(year), Number(month), Number(day));
    return `${pad(parts.year, 4)}/${pad(parts.month)}/${pad(parts.day)}`;
  });
}

/** Replaces all complete Jalali dates within a text with ISO dates and leaves everything else alone. */
export function jalaliTextToISO(text:string):string {
  return toLatinDigits(text).replace(JALALI_DATES, (match, year:string, month:string, day:string) =>
    toISO(Number(year), Number(month), Number(day)) ?? match);
}

function monthsPer(unit:CalendarUnit):number|null {
  switch (unit) {
    case 'month': return 1;
    case 'quarter': return 3;
    case 'year': return 12;
    default: return null;
  }
}

function setDate(date:Moment, to:Date):Moment {
  return date.clone().set({ year: to.getFullYear(), month: to.getMonth(), date: to.getDate() });
}

export function startOfCalendarUnit(date:Moment, unit:CalendarUnit):Moment {
  const months = monthsPer(unit);
  if (!jalali || months === null) return date.clone().startOf(unit);

  const { year, month } = partsOf(date);
  return setDate(date, jalaliToDate(year, Math.floor((month - 1) / months) * months)).startOf('day');
}

/** The start of the unit that follows the one including the date. */
export function nextCalendarUnit(date:Moment, unit:CalendarUnit):Moment {
  const months = monthsPer(unit);
  if (!jalali || months === null) return date.clone().startOf(unit).add(1, unit);

  const { year, month } = partsOf(startOfCalendarUnit(date, unit));
  return setDate(date, jalaliToDate(year, month - 1 + months)).startOf('day');
}

export function endOfCalendarUnit(date:Moment, unit:CalendarUnit):Moment {
  return nextCalendarUnit(date, unit).subtract(1, 'millisecond');
}

/** The year and the index of the month a date is in, as counted by the date pickers. */
export function calendarMonthOf(date:Date):{ year:number, month:number } {
  if (!jalali) return { year: date.getFullYear(), month: date.getMonth() };

  const { year, month } = jalaliParts(date);
  return { year, month: month - 1 };
}

/** A date within the given month of a date picker. */
export function dateInCalendarMonth(year:number, monthIndex:number):Date {
  return jalali ? jalaliToDate(year, monthIndex, 2) : new Date(Date.UTC(year, monthIndex, 2));
}
