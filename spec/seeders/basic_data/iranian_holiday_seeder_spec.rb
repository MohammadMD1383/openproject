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

RSpec.describe BasicData::IranianHolidaySeeder do
  subject(:seeder) { described_class.new }

  before { travel_to Time.utc(2026, 12, 25, 12) }

  it "adds the fixed holidays of the current and the following Jalali years in Persian" do
    I18n.with_locale(:fa) { seeder.seed! }

    expect(NonWorkingDay.count).to eq(50)
    expect(NonWorkingDay.pluck(:date)).to include(Date.new(2026, 3, 21), Date.new(2027, 2, 11), Date.new(2027, 3, 21))
  end

  it "does nothing in other languages" do
    I18n.with_locale(:en) { seeder.seed! }

    expect(NonWorkingDay.count).to eq(0)
  end

  it "leaves existing non-working days alone" do
    create(:non_working_day)

    expect { I18n.with_locale(:fa) { seeder.seed! } }.not_to change(NonWorkingDay, :count)
  end
end
