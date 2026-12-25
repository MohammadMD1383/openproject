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

import moment from 'moment';
import {
  endOfCalendarUnit,
  formatInCalendar,
  isoToJalaliText,
  jalaliParts,
  jalaliTextToISO,
  jalaliToDate,
  jalaliWeek,
  nextCalendarUnit,
  parseLeadingJalaliDate,
  startOfCalendarUnit,
  useJalaliCalendar,
} from './jalali';

describe('jalali', () => {
  beforeEach(() => useJalaliCalendar(true));
  afterEach(() => useJalaliCalendar(false));

  const iso = (date:moment.Moment) => date.format('YYYY-MM-DD');

  it('agrees with the Persian calendar of the browser', () => {
    const reference = new Intl.DateTimeFormat('en-u-ca-persian', { year: 'numeric', month: 'numeric', day: 'numeric' });

    for (let day = 0; day < 40 * 365; day += 11) {
      const date = new Date(2005, 0, 1 + day);
      const { year, month, day: dayOfMonth } = jalaliParts(date);
      const parts = Object.fromEntries(reference.formatToParts(date).map(({ type, value }) => [type, value]));

      expect([year, month, dayOfMonth].map(String)).toEqual([parts.year, parts.month, parts.day]);
      expect(jalaliToDate(year, month - 1, dayOfMonth).getTime()).toEqual(date.getTime());
    }
  });

  describe('formatInCalendar', () => {
    it.each([
      ['L', '1405/10/04'],
      ['YYYY-MM-DD', '1405-10-04'],
      ['D MMMM YYYY', '4 دی 1405'],
      ['MMM DD, YYYY', '4 دی 1405'],
      ['YY/M/D', '05/10/4'],
      ['Q', '4'],
      ['[on] D', 'on 4'],
      ['YYYY/MM/DD HH:mm', '1405/10/04 13:05'],
    ])('formats %s', (format, expected) => {
      expect(formatInCalendar(moment('2026-12-25T13:05:00'), format)).toEqual(expected);
    });

    it('leaves dates alone without the Jalali calendar', () => {
      useJalaliCalendar(false);

      expect(formatInCalendar(moment('2026-12-25'), 'YYYY-MM-DD')).toEqual('2026-12-25');
    });
  });

  describe('jalaliWeek', () => {
    it.each([
      ['2026-03-21', 1],
      ['2026-03-27', 1],
      ['2026-03-28', 2],
      ['2025-03-21', 1],
      ['2025-03-22', 2],
    ])('numbers the week of %s', (date, week) => {
      expect(jalaliWeek(moment(date).toDate())).toEqual(week);
    });
  });

  it('finds the bounds of calendar units', () => {
    const date = moment('2026-12-25');

    expect(iso(startOfCalendarUnit(date, 'month'))).toEqual('2026-12-22');
    expect(iso(endOfCalendarUnit(date, 'month'))).toEqual('2027-01-20');
    expect(iso(startOfCalendarUnit(date, 'quarter'))).toEqual('2026-12-22');
    expect(iso(nextCalendarUnit(date, 'quarter'))).toEqual('2027-03-21');
    expect(iso(startOfCalendarUnit(date, 'year'))).toEqual('2026-03-21');
    expect(iso(nextCalendarUnit(date, 'year'))).toEqual('2027-03-21');
  });

  it('converts complete dates within texts', () => {
    expect(isoToJalaliText('2026-12-25 - 2026-12-26')).toEqual('1405/10/04 - 1405/10/05');
    expect(jalaliTextToISO('1405/10/04 - 1405-10-05')).toEqual('2026-12-25 - 2026-12-26');
    expect(jalaliTextToISO('۱۴۰۵/۱۰/۰۴')).toEqual('2026-12-25');
    expect(jalaliTextToISO('2026-12-25')).toEqual('2026-12-25');
    expect(jalaliTextToISO('1405/12/30')).toEqual('1405/12/30');
    expect(jalaliTextToISO('1405/1')).toEqual('1405/1');
  });

  it('parses dates in display formats', () => {
    expect(parseLeadingJalaliDate('1405/10/04 13:05', 'L')).toEqual({ date: '2026-12-25', rest: '13:05' });
    expect(parseLeadingJalaliDate('4 دی 1405 13:05', 'D MMMM YYYY')).toEqual({ date: '2026-12-25', rest: '13:05' });
    expect(parseLeadingJalaliDate('1405/13/04', 'L')).toBeNull();
  });
});
