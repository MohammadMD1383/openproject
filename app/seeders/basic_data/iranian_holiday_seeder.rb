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

module BasicData
  # Adds the public holidays of Iran with a fixed date in the Jalali calendar. Religious holidays follow
  # the lunar calendar and are announced yearly, so they are left to the administrators.
  class IranianHolidaySeeder < Seeder
    YEARS = 5

    HOLIDAYS = {
      [1, 1] => "نوروز",
      [1, 2] => "نوروز",
      [1, 3] => "نوروز",
      [1, 4] => "نوروز",
      [1, 12] => "روز جمهوری اسلامی",
      [1, 13] => "روز طبیعت",
      [3, 14] => "رحلت امام خمینی",
      [3, 15] => "قیام ۱۵ خرداد",
      [11, 22] => "پیروزی انقلاب اسلامی",
      [12, 29] => "ملی شدن صنعت نفت"
    }.freeze

    def seed_data!
      first_year = OpenProject::Internationalization::JalaliDate.from(Date.current).year

      (first_year...(first_year + YEARS)).each { |year| seed_year(year) }
    end

    def applicable?
      I18n.locale == :fa && NonWorkingDay.none?
    end

    def not_applicable_message
      "Skipping Iranian holidays as they are only added to new Persian instances"
    end

    private

    def seed_year(year)
      HOLIDAYS.each do |(month, day), name|
        date = OpenProject::Internationalization::JalaliDate.new(year, month, day).to_date
        NonWorkingDay.create!(name:, date:)
      end
    end
  end
end
