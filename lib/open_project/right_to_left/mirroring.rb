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
  module RightToLeft
    # Mirrors the layout of documents that Prawn creates in right-to-left languages.
    module Mirroring
      OPPOSITE = { left: :right, right: :left }.freeze

      module_function

      def active?
        OpenProject::Internationalization::TextDirection.rtl?
      end

      # Alignments refer to the reading direction, as everything is written for left-to-right languages.
      def align(align, text_direction)
        return OPPOSITE.fetch(align || :left, align) if active?

        text_direction == :rtl && [nil, :left].include?(align) ? :right : align
      end

      # Prepended to Prawn::Document
      module Document
        def indent(left, right = 0, &)
          Mirroring.active? ? super(right, left, &) : super
        end

        def width_of(string, options = {})
          super(ArabicShaper.shape(string), options)
        end

        def draw_text(text, options)
          super(BidiOrder.visual_text(ArabicShaper.shape(text.to_s)), options)
        end
      end

      # Prepended to Prawn::Table
      module Table
        def position_cells
          cells.each { |cell| mirror_sides(cell) } if Mirroring.active?
          super
          return unless Mirroring.active?

          total = column_widths.sum
          cells.each { |cell| cell.x = total - cell.x - cell.width_ignoring_span }
          align_spanned_cells
        end

        private

        # A cell is positioned by its left edge, which is that of its last column when it spans several
        def align_spanned_cells
          cells.each { |cell| cell.x = [cell.x, *cell.dummy_cells.map(&:x)].min }
        end

        def mirror_sides(cell) # rubocop:disable Metrics/AbcSize
          return if cell.is_a?(Prawn::Table::Cell::SpanDummy)

          cell.borders = cell.borders.map { |side| OPPOSITE.fetch(side, side) }
          cell.padding = mirrored(cell.padding)
          cell.border_width = mirrored(cell.border_widths)
          cell.border_color = mirrored(cell.border_colors)
          cell.border_line = mirrored(cell.border_lines)
        end

        # Prawn lists sides as top, right, bottom, left
        def mirrored(sides)
          sides.values_at(0, 3, 2, 1)
        end
      end
    end
  end
end
