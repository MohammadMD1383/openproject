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

require "spec_helper"

RSpec.describe OpenProject::Internationalization::JalaliDate do
  def jalali(date)
    described_class.from(Date.iso8601(date)).then { |converted| [converted.year, converted.month, converted.day] }
  end

  describe ".from" do
    it "converts known dates", :aggregate_failures do
      expect(jalali("1979-02-11")).to eq([1357, 11, 22])
      expect(jalali("2025-03-20")).to eq([1403, 12, 30])
      expect(jalali("2025-03-21")).to eq([1404, 1, 1])
      expect(jalali("2026-03-21")).to eq([1405, 1, 1])
      expect(jalali("2026-12-25")).to eq([1405, 10, 4])
      expect(jalali("2027-01-01")).to eq([1405, 10, 11])
    end

    it "converts back to the same date for two centuries" do
      dates = Date.new(1900, 1, 1)..Date.new(2100, 12, 31)

      expect(dates.reject { |date| described_class.from(date).to_date == date }).to be_empty
    end
  end

  describe "#leap?" do
    it "knows the leap years" do
      expect((1395..1412).select { |year| described_class.new(year, 1, 1).leap? }).to eq([1395, 1399, 1403, 1408, 1412])
    end
  end

  describe "#advance_months" do
    it "crosses years and shortens the day to the length of the month", :aggregate_failures do
      expect(described_class.new(1405, 6, 31).advance_months(1)).to eq(described_class.new(1405, 7, 30))
      expect(described_class.new(1405, 11, 30).advance_months(1)).to eq(described_class.new(1405, 12, 29))
      expect(described_class.new(1405, 1, 5).advance_months(-1)).to eq(described_class.new(1404, 12, 5))
    end
  end

  describe ".all_month" do
    let(:date) { Date.new(2026, 12, 25) }

    it "is the Jalali month in Persian" do
      I18n.with_locale(:fa) do
        expect(described_class.all_month(date)).to eq(Date.new(2026, 12, 22)..Date.new(2027, 1, 20))
      end
    end

    it "is the Gregorian month in other languages" do
      expect(described_class.all_month(date)).to eq(date.all_month)
    end
  end

  describe ".all_quarter" do
    let(:date) { Date.new(2026, 12, 25) }

    it "covers the season in Persian" do
      I18n.with_locale(:fa) do
        expect(described_class.all_quarter(date)).to eq(Date.new(2026, 12, 22)..Date.new(2027, 3, 20))
      end
    end

    it "covers the Gregorian quarter in other locales" do
      expect(described_class.all_quarter(date)).to eq(date.all_quarter)
    end
  end

  describe "localization" do
    let(:date) { Date.new(2026, 12, 25) }
    let(:time) { Time.utc(2026, 12, 25, 14, 5) }

    it "uses the Jalali calendar in Persian", :aggregate_failures do
      I18n.with_locale(:fa) do
        expect(I18n.l(date, format: "%Y-%m-%d")).to eq("1405-10-04")
        expect(I18n.l(date, format: "%-d %B %Y")).to eq("4 دی 1405")
        expect(I18n.l(date, format: "%A")).to eq(I18n.t("date.day_names")[5])
        expect(I18n.l(time, format: "%Y/%m/%d %H:%M")).to eq("1405/10/04 14:05")
        expect(I18n.l(date)).to include("1405")
      end
    end

    it "keeps the Gregorian calendar in other languages" do
      expect(I18n.l(date, format: "%Y-%m-%d")).to eq("2026-12-25")
    end

    context "when the calendar is disabled", with_settings: { jalali_calendar: false } do
      it "keeps the Gregorian calendar in Persian" do
        I18n.with_locale(:fa) { expect(I18n.l(date, format: "%Y-%m-%d")).to eq("2026-12-25") }
      end
    end
  end
end
