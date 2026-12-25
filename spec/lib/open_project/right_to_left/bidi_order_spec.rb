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

RSpec.describe OpenProject::RightToLeft::BidiOrder do
  def visual(text, base: :rtl)
    described_class.visual_order(text, base:).map(&:last).join
  end

  it "reverses right-to-left text" do
    expect(visual("ابج")).to eq("جبا")
  end

  it "keeps left-to-right text" do
    expect(visual("Task #1 (open)", base: :ltr)).to eq("Task #1 (open)")
  end

  it "keeps the order of numbers and dates" do
    expect(visual("ا 125")).to eq("125 ا")
    expect(visual("ا 1405/10/04")).to eq("1405/10/04 ا")
    expect(visual("1405/10/04 12:30")).to eq("12:30 1405/10/04")
  end

  it "keeps the order of embedded left-to-right words" do
    expect(visual("ا Open Project ب")).to eq("ب Open Project ا")
  end

  it "embeds right-to-left words in left-to-right text" do
    expect(visual("Name: اب ج!", base: :ltr)).to eq("Name: ج با!")
  end

  it "mirrors brackets of right-to-left text" do
    expect(visual("ا (ب)")).to eq("(ب) ا")
  end

  it "keeps marks after their letter" do
    expect(visual("بَا")).to eq("ابَ")
  end

  it "knows the direction of the first letter" do
    expect(described_class.base_direction("12 اب C")).to eq(:rtl)
    expect(described_class.base_direction("12 C اب")).to eq(:ltr)
    expect(described_class.base_direction("12")).to be_nil
  end
end
