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
    # Brings the characters of a line into the order they are drawn in from left to right. Implements the
    # rules of the Unicode Bidirectional Algorithm (UAX #9) for implicit directions, as lines of text have
    # no explicit embeddings.
    module BidiOrder
      RTL_LETTER = /[\p{Arabic}\p{Hebrew}\u200F&&[^\p{Nd}\p{Mn}\p{P}\p{S}]]/
      MIRRORED = "()[]{}<>«»‹›".chars.each_slice(2).flat_map { |a, b| [[a, b], [b, a]] }.to_h.freeze

      module_function

      def rtl?(text)
        text.match?(RTL_LETTER)
      end

      # The direction of the first letter
      def base_direction(text)
        letter = text[/\p{L}/]
        return if letter.nil?

        rtl?(letter) ? :rtl : :ltr
      end

      # Returns the characters in visual order as pairs of their index and the character to draw.
      def visual_order(text, base:)
        chars = text.chars
        levels = levels_for(chars, base)
        order = keep_marks_after_letters(chars, reorder(levels), levels)

        order.map { |index| [index, levels[index].odd? ? MIRRORED.fetch(chars[index], chars[index]) : chars[index]] }
      end

      # The characters of a line in the order they are drawn in
      def visual_text(text)
        return text unless rtl?(text)

        visual_order(text, base: base_direction(text)).map(&:last).join
      end

      def levels_for(chars, base)
        types = resolve_neutrals(resolve_numbers(chars.map { |char| type_of(char) }, base), base)

        types.map do |type|
          case type
          when :R then 1
          when :L then base == :rtl ? 2 : 0
          else 2
          end
        end
      end

      def type_of(char)
        case char
        when /[0-9۰-۹]/ then :EN
        when /[٠-٩٫٬]/ then :AN
        when RTL_LETTER then :R
        when /\p{Mn}/ then :NSM
        when /\p{L}|\p{So}/ then :L
        when /[+-]/ then :ES
        when %r{[,./:،]} then :CS
        when /[#$%°٪\p{Sc}]/ then :ET
        else :ON
        end
      end

      def resolve_numbers(types, base)
        types = resolve_marks(types)
        types = numbers_after_letters(types)
        types = separators_between_numbers(types)
        types = terminators_next_to_numbers(types)
        types = types.map { |type| %i[ES CS ET].include?(type) ? :ON : type }

        numbers_in_ltr_text(types, base)
      end

      def resolve_marks(types)
        types.each_with_object([]) { |type, result| result << (type == :NSM ? result.last || :ON : type) }
      end

      def numbers_after_letters(types)
        strong = nil
        types.map do |type|
          strong = type if %i[L R].include?(type)
          type == :EN && strong == :R ? :AN : type
        end
      end

      def separators_between_numbers(types)
        types.each_with_index.map do |type, index|
          next type unless %i[ES CS].include?(type) && index.positive?

          before, after = types.values_at(index - 1, index + 1)
          before == after && (before == :EN || (before == :AN && type == :CS)) ? before : type
        end
      end

      def terminators_next_to_numbers(types)
        runs = runs_of(types)

        runs.each_with_index.flat_map do |run, index|
          neighbours = [index.zero? ? nil : runs[index - 1].last, runs[index + 1]&.first]
          run.first == :ET && neighbours.include?(:EN) ? run.map { :EN } : run
        end
      end

      def runs_of(types)
        types.chunk_while { |a, b| a == b }.to_a
      end

      def numbers_in_ltr_text(types, base)
        strong = base == :rtl ? :R : :L
        types.map do |type|
          strong = type if %i[L R].include?(type)
          type == :EN && strong == :L ? :L : type
        end
      end

      def resolve_neutrals(types, base) # rubocop:disable Metrics/AbcSize
        default = base == :rtl ? :R : :L
        direction = ->(type) { type == :L ? :L : :R }
        runs = runs_of(types)

        runs.each_with_index.flat_map do |run, index|
          next run unless run.first == :ON

          before = index.zero? ? default : direction.call(runs[index - 1].last)
          after = runs[index + 1] ? direction.call(runs[index + 1].first) : default
          [before == after ? before : default] * run.size
        end
      end

      def reorder(levels)
        order = levels.each_index.to_a

        levels.max.to_i.downto(1) do |level|
          order = order
            .chunk_while { |a, b| (levels[a] >= level) == (levels[b] >= level) }
            .flat_map { |run| levels[run.first] >= level ? run.reverse : run }
        end

        order
      end

      def keep_marks_after_letters(chars, order, levels)
        order
          .slice_when { |a, _| !(levels[a].odd? && chars[a].match?(/\p{Mn}/)) }
          .flat_map { |run| run.size > 1 ? run.reverse : run }
      end
    end
  end
end
