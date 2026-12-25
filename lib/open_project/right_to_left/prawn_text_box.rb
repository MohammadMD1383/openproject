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
    # Prepended to Prawn's text boxes to support right-to-left scripts, which Prawn neither shapes nor orders.
    #
    # Letters are shaped before the text is wrapped, as that changes their width. The order of a line is
    # only known once it is wrapped, so it is changed when the line gets printed. The text that the box
    # reports as printed keeps its reading order, so that it can be drawn again.
    module PrawnTextBox
      def initialize(formatted_text, options = {})
        text = formatted_text.map { |fragment| fragment[:text].to_s }.join
        @base_direction = BidiOrder.base_direction(text) || locale_direction
        options = options.merge(align: Mirroring.align(options[:align], @base_direction))

        super
      end

      private

      def original_text=(formatted_text)
        super(formatted_text.map { |fragment| fragment.merge(text: ArabicShaper.shape(fragment[:text].to_s)) })
      end

      def print_line
        line = @arranger.fragments.map(&:text).join
        return super unless BidiOrder.rtl?(line)

        order_visually
        super.tap { @printed_lines[-1] = line.chomp }
      end

      def locale_direction
        Mirroring.active? ? :rtl : :ltr
      end

      def order_visually # rubocop:disable Metrics/AbcSize
        fragments = @arranger.fragments
        line_end = fragments.last.text == "\n" ? [fragments.last] : []
        pieces = fragments.first(fragments.size - line_end.size)
        owners = pieces.flat_map { |fragment| [fragment] * fragment.text.length }

        drawn = BidiOrder
          .visual_order(pieces.map(&:text).join, base: @base_direction)
          .chunk_while { |(a, _), (b, _)| owners[a].equal?(owners[b]) }
          .map { |run| piece_of(owners[run.first.first], run.map(&:last).join) }

        fragments.replace(drawn + line_end)
      end

      def piece_of(fragment, text)
        # Spaces at the end of the line have already been removed, those of a piece matter
        state = fragment.format_state.except(:exclude_trailing_white_space)
        Prawn::Text::Formatted::Fragment.new(text, state, @document).tap do |piece|
          @arranger.send(:fragment_measurements=, piece)
        end
      end
    end
  end
end
