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
import moment from 'moment';
import { Calendar } from '@fullcalendar/core';
import dayGridPlugin from '@fullcalendar/daygrid';
import { useJalaliCalendar } from 'core-common/calendar/jalali';
import { initializeJalaliCalendar, jalaliTitle } from './init-jalali';

describe('jalaliTitle', () => {
  const at = (year:number, month:number, day:number) => ({ array: [year, month, day] }) as never;

  it.each([
    [[1405, 9, 4], [1405, 9, 4], '4 دی 1405'],
    [[1405, 9, 1], [1405, 9, 30], 'دی 1405'],
    [[1405, 9, 5], [1405, 9, 11], '5 – 11 دی 1405'],
    [[1405, 8, 28], [1405, 9, 4], '28 آذر – 4 دی 1405'],
    [[1405, 11, 28], [1406, 0, 5], '28 اسفند 1405 – 5 فروردین 1406'],
    [[1405, 0, 1], [1405, 11, 29], 'فروردین – اسفند 1405'],
  ])('names the range from %s to %s', (start, end, expected) => {
    expect(jalaliTitle({
      start: at(start[0], start[1], start[2]),
      end: at(end[0], end[1], end[2]),
    })).toEqual(expected);
  });
});

describe('initializeJalaliCalendar', () => {
  let calendar:Calendar;
  let picker:flatpickr.Instance;

  beforeAll(() => {
    window.I18n = { t: () => ['ی', 'د', 'س', 'چ', 'پ', 'ج', 'ش'] } as unknown as typeof window.I18n;
    document.body.innerHTML = '<div id="calendar"></div><input id="picker"><input type="date" value="2026-12-25">';
    initializeJalaliCalendar();

    calendar = new Calendar(document.getElementById('calendar')!, {
      plugins: [dayGridPlugin], initialView: 'dayGridMonth', initialDate: '2026-12-25', firstDay: 6,
    });
    picker = flatpickr(document.getElementById('picker')!, { defaultDate: '2026-12-25' });
  });

  afterAll(() => {
    picker.destroy();
    calendar.destroy();
    useJalaliCalendar(false);
    document.body.innerHTML = '';
  });

  it('makes calendars show Jalali months', () => {
    expect(calendar.view.title).toEqual('دی 1405');
    expect(calendar.view.currentStart.toISOString().slice(0, 10)).toEqual(moment('2026-12-22').toISOString().slice(0, 10));
    expect(calendar.view.activeStart.getDay()).toEqual(6);
  });

  it('makes calendars navigate by Jalali months', () => {
    calendar.next();
    expect(calendar.view.title).toEqual('بهمن 1405');
    calendar.prev();
    expect(calendar.view.title).toEqual('دی 1405');
  });

  it('makes date pickers show Jalali months while they keep ISO dates', () => {
    expect([picker.currentYear, picker.currentMonth]).toEqual([1405, 9]);
    expect(picker.calendarContainer.querySelector('.selected')!.textContent).toEqual('4');
    expect(picker.calendarContainer.querySelectorAll('.flatpickr-day:not(.prevMonthDay, .nextMonthDay)')).toHaveLength(30);
    expect(picker.input.value).toEqual('2026-12-25');
  });

  it('replaces native date inputs', () => {
    const input = document.querySelector<HTMLInputElement>('input[value="2026-12-25"]')!;

    expect(input.type).toEqual('text');
    expect(input.value).toEqual('2026-12-25');
  });
});
