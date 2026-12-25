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

module OpenProject
  module Internationalization
    # The Jalali (Solar Hijri) calendar, used in Iran and Afghanistan.
    #
    # Dates stay Gregorian everywhere in the application, the database and the API. This module only
    # converts them for display.
    class JalaliDate
      include Comparable

      MONTH_NAMES = %w[فروردین اردیبهشت خرداد تیر مرداد شهریور مهر آبان آذر دی بهمن اسفند].freeze

      # Years in which the regular 33 year cycle of leap years is broken
      BREAKS = [
        -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210,
        1635, 2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178
      ].freeze

      attr_reader :year, :month, :day

      class << self
        def active?(locale = ::I18n.locale)
          locale.to_s == "fa" && Setting.jalali_calendar?
        end

        def from(date) # rubocop:disable Metrics/AbcSize
          date = date.to_date
          year = date.year - 621
          new_year = new_year_of(year)
          if date < new_year
            year -= 1
            new_year = new_year_of(year)
          end

          offset = (date - new_year).to_i
          month, day = offset < 186 ? offset.divmod(31) : (offset - 186).divmod(30).then { |m, d| [m + 6, d] }
          new(year, month + 1, day + 1)
        end

        # The date in the calendar of the current locale, to compare its year and month
        def localized(date)
          active? ? from(date) : date
        end

        # The Gregorian date of the first of Farvardin
        def new_year_of(year)
          ::Date.new(year + 621, 3, march_day_of_new_year(year))
        end

        # The first to the last day of the calendar month that includes the date
        # in the calendar of the current locale
        def all_month(date)
          return date.all_month unless active?

          from(date).beginning_of_month.then { |first| first.to_date..(first.next_month.to_date - 1) }
        end

        # The first to the last day of the quarter that includes the date in the calendar of the current locale
        def all_quarter(date)
          return date.all_quarter unless active?

          local = from(date)
          first = new(local.year, (((local.month - 1) / 3) * 3) + 1, 1)
          first.to_date..(first.advance_months(3).to_date - 1)
        end

        # Moves the date by whole calendar months in the calendar of the current locale
        def advance_months(date, months)
          active? ? from(date).advance_months(months).to_date : date.advance(months:)
        end

        private

        def march_day_of_new_year(year) # rubocop:disable Metrics/AbcSize
          raise ArgumentError, "Unsupported Jalali year #{year}" unless year.between?(BREAKS.first, BREAKS.last - 1)

          leaps = -14
          previous = BREAKS.first
          BREAKS.drop(1).each do |current|
            jump = current - previous
            if year < current
              passed = year - previous
              leaps += (passed / 33 * 8) + (((passed % 33) + 3) / 4)
              leaps += 1 if jump % 33 == 4 && jump - passed == 4
              break
            end

            leaps += (jump / 33 * 8) + (jump % 33 / 4)
            previous = current
          end

          gregorian_year = year + 621
          20 + leaps - ((gregorian_year / 4) - (((gregorian_year / 100) + 1) * 3 / 4) - 150)
        end
      end

      def initialize(year, month, day)
        @year = year
        @month = month
        @day = day
      end

      def to_date
        self.class.new_year_of(year) + yday - 1
      end

      def yday
        ((month - 1) * 31) - [month - 7, 0].max + day
      end

      def leap?
        (self.class.new_year_of(year + 1) - self.class.new_year_of(year)).to_i == 366
      end

      def days_in_month
        return 31 if month <= 6
        return 30 if month < 12 || leap?

        29
      end

      def beginning_of_month
        self.class.new(year, month, 1)
      end

      def next_month
        advance_months(1)
      end

      def advance_months(months)
        years, month_index = (month - 1 + months).divmod(12)
        first = self.class.new(year + years, month_index + 1, 1)
        self.class.new(first.year, first.month, [day, first.days_in_month].min)
      end

      # Replaces the directives of a strftime format that depend on the calendar with their values,
      # leaving weekday and time of day for the regular formatting.
      def expand(format)
        format.gsub(/%([-0^#_]*)(\d*)([%YyCmdejBbhFxDG])/) do |directive|
          value = directive_value(Regexp.last_match(3))
          value.nil? ? directive : pad(value, Regexp.last_match(1), Regexp.last_match(3)).gsub("%", "%%")
        end
      end

      def <=>(other)
        to_date <=> other.to_date
      end

      private

      def directive_value(directive) # rubocop:disable Metrics/AbcSize
        case directive
        when "Y", "G" then year
        when "y" then year % 100
        when "C" then year / 100
        when "m" then month
        when "d", "e" then day
        when "j" then yday
        when "B", "b", "h" then MONTH_NAMES[month - 1]
        when "F" then [year.to_s.rjust(4, "0"), *two_digits(month, day)].join("-")
        when "D", "x" then [year.to_s.rjust(4, "0"), *two_digits(month, day)].join("/")
        end
      end

      def two_digits(*values) = values.map { |value| value.to_s.rjust(2, "0") }

      def pad(value, flags, directive)
        return value.to_s if value.is_a?(String) || flags.include?("-")

        width = { "Y" => 4, "G" => 4, "j" => 3 }.fetch(directive, 2)
        value.to_s.rjust(width, directive == "e" || flags.include?("_") ? " " : "0")
      end
    end
  end
end
