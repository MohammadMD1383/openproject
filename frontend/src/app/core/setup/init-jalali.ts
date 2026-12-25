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

import flatpickr from 'flatpickr';
import { BASE_OPTION_DEFAULTS, registerCalendarSystem } from '@fullcalendar/core/internal.js';
import type { VerboseFormattingArg } from '@fullcalendar/core/internal.js';
import { jalaaliMonthLength, toGregorian, toJalaali } from 'jalaali-js';
import {
  JALALI_MONTHS, jalaliParts, jalaliToDate, jalaliWeek, useJalaliCalendar,
} from 'core-common/calendar/jalali';
import { showJalaliDates } from 'core-common/calendar/jalali-date-input';

const DATE_INPUTS = [
  'input[type="date"]',
  'input[name="work_package[start_date]"]',
  'input[name="work_package[due_date]"]',
].join(',');

// FullCalendar works with UTC dates and month indexes
class JalaliCalendarSystem {
  getMarkerYear(marker:Date) { return this.markerToArray(marker)[0]; }

  getMarkerMonth(marker:Date) { return this.markerToArray(marker)[1]; }

  getMarkerDay(marker:Date) { return this.markerToArray(marker)[2]; }

  arrayToMarker([year, month = 0, day = 1, hour = 0, minute = 0, second = 0, millisecond = 0]:number[]):Date {
    const { gy, gm, gd } = toGregorian(year + Math.floor(month / 12), (((month % 12) + 12) % 12) + 1, 1);
    return new Date(Date.UTC(gy, gm - 1, gd + day - 1, hour, minute, second, millisecond));
  }

  markerToArray(marker:Date):number[] {
    const { jy, jm, jd } = toJalaali(marker.getUTCFullYear(), marker.getUTCMonth() + 1, marker.getUTCDate());
    return [
      jy, jm - 1, jd,
      marker.getUTCHours(), marker.getUTCMinutes(), marker.getUTCSeconds(), marker.getUTCMilliseconds(),
    ];
  }
}

/** The title of a calendar view, e.g. "دی 1405" or "28 آذر – 4 دی 1405". */
export function jalaliTitle({ start, end }:Pick<VerboseFormattingArg, 'start'|'end'>):string {
  const [startYear, startMonth, startDay] = start.array;
  const [endYear, endMonth, endDay] = (end ?? start).array;
  const title = (day:number|null, month:number|null, year:number|null) =>
    [day, month === null ? null : JALALI_MONTHS[month], year].filter((part) => part !== null).join(' ');

  const sameYear = startYear === endYear;
  const sameMonth = sameYear && startMonth === endMonth;
  const lastDay = jalaaliMonthLength(endYear, endMonth + 1);

  if (sameMonth && startDay === endDay) return title(endDay, endMonth, endYear);
  if (startDay === 1 && endDay === lastDay) {
    return sameMonth ? title(null, endMonth, endYear) : `${title(null, startMonth, sameYear ? null : startYear)} – ${title(null, endMonth, endYear)}`;
  }

  return `${title(startDay, sameMonth ? null : startMonth, sameYear ? null : startYear)} – ${title(endDay, endMonth, endYear)}`;
}

function decorate(root:ParentNode) {
  root.querySelectorAll<HTMLInputElement>(DATE_INPUTS).forEach((input) => {
    const native = input.type === 'date';
    showJalaliDates(input);
    if (native && !input.readOnly) attachPicker(input);
  });
}

// Browsers only offer a Gregorian picker for date inputs
function attachPicker(input:HTMLInputElement) {
  const dialog = input.closest<HTMLElement>('dialog');
  let picker:flatpickr.Instance|undefined;

  input.addEventListener('focus', () => {
    if (picker) return;

    picker = flatpickr(input, {
      allowInput: true,
      disableMobile: true,
      dateFormat: 'Y-m-d',
      defaultDate: input.value || undefined,
      minDate: input.min || undefined,
      maxDate: input.max || undefined,
      appendTo: dialog ?? undefined,
      positionElement: input,
      onReady: (_dates, _text, instance) => instance.calendarContainer.classList.add('op-datepicker-modal--flatpickr-instance'),
      onChange: () => input.dispatchEvent(new Event('input', { bubbles: true })),
    });
    picker.open();
  });
}

export function initializeJalaliCalendar():void {
  useJalaliCalendar(true);
  registerCalendarSystem('gregory', JalaliCalendarSystem);
  Object.assign(BASE_OPTION_DEFAULTS, { titleFormat: jalaliTitle });

  flatpickr.setCalendarSystem({
    year: (date:Date) => jalaliParts(date).year,
    month: (date:Date) => jalaliParts(date).month - 1,
    day: (date:Date) => jalaliParts(date).day,
    date: jalaliToDate,
    daysInMonth: (month:number, year:number) =>
      Math.round((jalaliToDate(year, month + 1).getTime() - jalaliToDate(year, month).getTime()) / 86_400_000),
  });
  flatpickr.setDefaults({ getWeek: jalaliWeek });
  flatpickr.localize({
    months: { shorthand: JALALI_MONTHS, longhand: JALALI_MONTHS },
    weekdays: {
      shorthand: window.I18n.t('date.abbr_day_names'),
      longhand: window.I18n.t('date.day_names'),
    },
    firstDayOfWeek: 6,
  } as unknown as flatpickr.CustomLocale);

  decorate(document);
  new MutationObserver((mutations) => {
    if (mutations.some(({ addedNodes }) => addedNodes.length > 0)) decorate(document);
  }).observe(document.documentElement, { childList: true, subtree: true });
}
