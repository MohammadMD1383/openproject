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
import type { TimelineOptions } from 'vis-timeline/standalone';
import { formatInCalendar, isJalaliCalendar } from 'core-common/calendar/jalali';

const MINOR_FORMATS:Record<string, string> = {
  weekday: 'dd D',
  day: 'D',
  week: 'w',
  month: 'D MMMM',
  year: 'YYYY',
};

const MAJOR_FORMATS:Record<string, string> = {
  weekday: 'MMMM YYYY',
  day: 'MMMM YYYY',
  week: 'MMMM YYYY',
  month: 'YYYY',
  year: '',
};

function labelWith(formats:Record<string, string>, fallback:string) {
  return (date:Date, scale:string) => formatInCalendar(moment(date.valueOf()), formats[scale] ?? fallback);
}

/**
 * vis-timeline places the ticks of its month scale at Gregorian months, hence their labels include
 * the day.
 */
export function jalaliAxisLabels():Pick<TimelineOptions, 'format'> {
  if (!isJalaliCalendar()) return {};

  return {
    format: {
      minorLabels: labelWith(MINOR_FORMATS, 'HH:mm'),
      majorLabels: labelWith(MAJOR_FORMATS, 'dddd D MMMM'),
    },
  };
}
