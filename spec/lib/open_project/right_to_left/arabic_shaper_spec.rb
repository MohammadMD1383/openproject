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

RSpec.describe OpenProject::RightToLeft::ArabicShaper do
  # Compares the forms by their name in Unicode
  def forms(text)
    described_class.shape(text).chars.map { |char| char.ord.to_s(16).upcase }
  end

  it "uses the form for the position of a letter" do
    # beh initial, beh medial, beh final
    expect(forms("ببب")).to eq(%w[FE91 FE92 FE90])
    # heh and the letters after dal start anew
    expect(forms("دود")).to eq(%w[FEA9 FEED FEA9])
  end

  it "supports the Persian letters" do
    expect(forms("پگچی")).to eq(%w[FB58 FB95 FB7D FBFD])
    expect(forms("ژ")).to eq(%w[FB8A])
  end

  it "joins lam and alef" do
    expect(forms("سلام")).to eq(%w[FEB3 FEFC FEE1])
  end

  it "separates letters at a zero-width non-joiner" do
    expect(forms("می\u200Cشود")).to eq(%w[FEE3 FBFD FEB7 FEEE FEA9])
  end

  it "ignores marks between letters" do
    expect(forms("بَب")).to eq(%w[FE91 64E FE90])
  end

  it "leaves other and already shaped text alone" do
    expect(described_class.shape("Task (1)")).to eq("Task (1)")
    expect(described_class.shape(described_class.shape("وظیفه"))).to eq(described_class.shape("وظیفه"))
  end
end
