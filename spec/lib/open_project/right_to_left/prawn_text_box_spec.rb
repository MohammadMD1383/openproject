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

RSpec.describe OpenProject::RightToLeft::PrawnTextBox do
  let(:document) { Exports::PDF::Common::View.new(locale).document }
  let(:locale) { :fa }

  def drawn(text, **)
    document.text(text, **)
    PDF::Inspector::Text.analyze(document.render)
  end

  it "draws shaped letters from left to right" do
    expect(drawn("سلام").strings).to eq(["\uFEE1\uFEFC\uFEB3"])
  end

  it "keeps spaces between fragments of different style" do
    strings = drawn("کار <b>مهم</b> است", inline_format: true).strings

    expect(strings.join).to eq(OpenProject::RightToLeft::ArabicShaper.shape("کار مهم است").reverse)
  end

  it "aligns text at the right in right-to-left locales" do
    expect(drawn("سلام").positions.first.first).to be > 400
  end

  it "reports the printed text in reading order" do
    box = Prawn::Text::Box.new("سلام دنیا", document:)
    box.render(dry_run: true)

    expect(box.text).to eq(OpenProject::RightToLeft::ArabicShaper.shape("سلام دنیا"))
  end

  context "with a left-to-right locale" do
    let(:locale) { :en }

    it "leaves left-to-right text alone" do
      text = drawn("Hello (world) 12")

      expect(text.strings).to eq(["Hello (world) 12"])
      expect(text.positions.first.first).to eq(36)
    end

    it "supports right-to-left text" do
      expect(drawn("سلام").strings).to eq(["\uFEE1\uFEFC\uFEB3"])
    end
  end
end
