# frozen_string_literal: true

#-- copyright
# OpenProject is an open source project management software.
# Copyright (C) the OpenProject GmbH
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License version 3.
#
# OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
# Copyright (C) 2006-2013 Jean-Philippe Lang
# Copyright (C) 2010-2013 the ChiliProject Team
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.
#
# See COPYRIGHT and LICENSE files for more details.
#++

module Exports::PDF::Components::Gantt
  class GanttBuilderQuarters < GanttBuilder
    def build_column_dates_range(range)
      range
        .map { |d| quarter_of(d).last }
        .uniq
    end

    def header_row_parts
      %i[years quarters]
    end

    def work_packages_on_date(date, work_packages)
      work_packages.select { |work_package| wp_on_quarter?(work_package, date) }
    end

    def calc_start_offset(work_package, date)
      quarter = quarter_of(date)
      start_date = work_package.start_date || work_package.due_date
      return 0 if start_date <= quarter.first

      width_per_day = @column_width.to_f / quarter.count
      (start_date - quarter.first).to_i * width_per_day
    end

    def calc_end_offset(work_package, date)
      quarter = quarter_of(date)
      end_date = work_package.due_date || work_package.start_date
      return 0 if end_date >= quarter.last

      width_per_day = @column_width.to_f / quarter.count
      @column_width - (((end_date - quarter.first).to_i + 1) * width_per_day)
    end

    def wp_on_quarter?(work_package, date)
      start_date, end_date = wp_dates(work_package)
      (quarter_of(start_date).first..quarter_of(end_date).last).cover?(date)
    end

    def quarter_of(date)
      OpenProject::Internationalization::JalaliDate.all_quarter(date)
    end
  end
end
