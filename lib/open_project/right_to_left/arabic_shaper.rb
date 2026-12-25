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
    # Replaces Arabic and Persian letters with the glyphs for their position in a word. This is only
    # needed where text is not rendered by a shaping engine, as in PDFs created by Prawn.
    module ArabicShaper
      # The first presentation form of each letter, followed by the final one and, for letters that join
      # with the next one, by the initial and the medial one.
      DUAL_JOINING = {
        "ئ" => 0xFE89, "ب" => 0xFE8F, "ت" => 0xFE95, "ث" => 0xFE99, "ج" => 0xFE9D, "ح" => 0xFEA1, "خ" => 0xFEA5,
        "س" => 0xFEB1, "ش" => 0xFEB5, "ص" => 0xFEB9, "ض" => 0xFEBD, "ط" => 0xFEC1, "ظ" => 0xFEC5, "ع" => 0xFEC9,
        "غ" => 0xFECD, "ف" => 0xFED1, "ق" => 0xFED5, "ك" => 0xFED9, "ل" => 0xFEDD, "م" => 0xFEE1, "ن" => 0xFEE5,
        "ه" => 0xFEE9, "ي" => 0xFEF1, "پ" => 0xFB56, "چ" => 0xFB7A, "ک" => 0xFB8E, "گ" => 0xFB92, "ی" => 0xFBFC
      }.freeze
      RIGHT_JOINING = {
        "آ" => 0xFE81, "أ" => 0xFE83, "ؤ" => 0xFE85, "إ" => 0xFE87, "ا" => 0xFE8D, "ة" => 0xFE93, "د" => 0xFEA9,
        "ذ" => 0xFEAB, "ر" => 0xFEAD, "ز" => 0xFEAF, "و" => 0xFEED, "ى" => 0xFEEF, "ژ" => 0xFB8A, "ۀ" => 0xFBA4,
        "لآ" => 0xFEF5, "لأ" => 0xFEF7, "لإ" => 0xFEF9, "لا" => 0xFEFB
      }.freeze
      FORMS = RIGHT_JOINING.merge(DUAL_JOINING).freeze

      UNSHAPED = /[#{FORMS.keys.join}\u200C\u200D]/
      TATWEEL = "ـ"
      HEH_WITH_HAMZA = "هٔ"
      MARK = /\p{Mn}/
      CLUSTER = /ل[آأإا]|./m
      JOIN_CONTROLS = /[\u200C\u200D]/
      # Drawn like the letter itself, which more fonts have a glyph for
      ISOLATED_WITHOUT_FORM = ["ۀ"].freeze

      module_function

      def shape(text) # rubocop:disable Metrics/AbcSize
        return text unless text.match?(UNSHAPED)

        clusters = text.gsub(HEH_WITH_HAMZA, "ۀ").scan(CLUSTER)
        letters = clusters.each_index.reject { |index| clusters[index].match?(MARK) }
        shaped = clusters.dup
        letters.each_with_index do |index, position|
          previous = position.zero? ? nil : clusters[letters[position - 1]]
          shaped[index] = form(clusters[index], previous, clusters[letters[position + 1] || clusters.size])
        end

        shaped.join.gsub(JOIN_CONTROLS, "")
      end

      def form(cluster, previous, following)
        first_form = FORMS[cluster]
        return cluster unless first_form

        after = joins_next?(previous)
        before = DUAL_JOINING.key?(cluster) && joins_previous?(following)
        return cluster if !after && !before && ISOLATED_WITHOUT_FORM.include?(cluster)

        (first_form + (after ? 1 : 0) + (before ? 2 : 0)).chr(Encoding::UTF_8)
      end

      def joins_next?(cluster)
        DUAL_JOINING.key?(cluster) || cluster == TATWEEL || cluster == "\u200D"
      end

      def joins_previous?(cluster)
        FORMS.key?(cluster) || cluster == TATWEEL || cluster == "\u200D"
      end
    end
  end
end
