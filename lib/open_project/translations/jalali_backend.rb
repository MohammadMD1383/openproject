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
  module Translations
    # Localizes dates and times in the Jalali calendar where the locale uses it.
    module JalaliBackend
      def localize(locale, object, format = :default, options = {})
        return super unless object.respond_to?(:to_date) && Internationalization::JalaliDate.active?(locale)

        if format.is_a?(Symbol)
          type = object.respond_to?(:sec) ? "time" : "date"
          format = I18n.t(:"#{type}.formats.#{format}", **options, raise: true, object:, locale:)
        end

        super(locale, object, Internationalization::JalaliDate.from(object).expand(format.to_s), options)
      end
    end
  end
end
