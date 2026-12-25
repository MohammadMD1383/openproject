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

RSpec.describe OpenProject::RightToLeft::Mirroring do
  let(:document) { Exports::PDF::Common::View.new(locale).document }
  let(:locale) { :fa }

  around { |example| I18n.with_locale(locale) { example.run } }

  def positions
    PDF::Inspector::Text.analyze(document.render).then { |text| text.strings.zip(text.positions.map(&:first)).to_h }
  end

  describe "tables" do
    let(:cells) do
      table = document.make_table([["a", "b", "c"], [{ content: "d", colspan: 2 }, "e"]],
                                  column_widths: [50, 100, 150],
                                  cell_style: { borders: [:left], padding: [1, 2, 3, 4] })
      table.cells.grep_v(Prawn::Table::Cell::SpanDummy).index_by(&:content)
    end

    it "starts with the first column at the right" do
      expect(cells.transform_values(&:x)).to eq("a" => 250, "b" => 150, "c" => 0, "d" => 150, "e" => 0)
    end

    it "swaps the sides of a cell" do
      expect(cells["a"]).to have_attributes(borders: [:right], padding: [1, 4, 3, 2])
    end

    context "with a left-to-right locale" do
      let(:locale) { :en }

      it "leaves the table alone" do
        expect(cells.transform_values(&:x)).to eq("a" => 0, "b" => 50, "c" => 150, "d" => 0, "e" => 150)
        expect(cells["a"]).to have_attributes(borders: [:left], padding: [1, 2, 3, 4])
      end
    end
  end

  it "indents from the right" do
    document.text("سلام")
    document.indent(50) { document.text("کار") }

    right_edges = document.bounds.absolute_right
    first, second = positions.map { |string, x| x + document.width_of(string) }
    expect(first).to be_within(0.5).of(right_edges)
    expect(second).to be_within(0.5).of(right_edges - 50)
  end

  it "draws positioned text shaped and in visual order" do
    document.draw_text("سلام", at: [0, 0])

    expect(positions.keys).to eq(["\uFEE1\uFEFC\uFEB3"])
  end

  it "swaps explicit alignments" do
    expect(described_class.align(:right, :rtl)).to eq(:left)
    expect(described_class.align(:left, :ltr)).to eq(:right)
    expect(described_class.align(:center, :rtl)).to eq(:center)
  end
end
