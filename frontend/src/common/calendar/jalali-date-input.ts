//-- copyright
// OpenProject is an open source project management software.
// Copyright (C) the OpenProject GmbH
//
// This program is free software; you can redistribute it and/or
// modify it under the terms of the GNU General Public License version 3.
//
// OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
// Copyright (C) 2006-2013 Jean-Philippe Lang
// Copyright (C) 2010-2013 the ChiliProject Team
//
// This program is free software; you can redistribute it and/or
// modify it under the terms of the GNU General Public License
// as published by the Free Software Foundation; either version 2
// of the License, or (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.
//
// See COPYRIGHT and LICENSE files for more details.
//++

import { isoToJalaliText, jalaliTextToISO } from './jalali';

const VALUE = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value')!;
const decorated = new WeakSet<HTMLInputElement>();
const ownedForms = new WeakSet<HTMLFormElement>();

const read = (input:HTMLInputElement) => VALUE.get!.call(input) as string;
const write = (input:HTMLInputElement, value:string) => VALUE.set!.call(input, value);

/**
 * Lets an input show and accept Jalali dates, while its `value` remains the ISO date that all
 * controllers, form bindings and the server work with.
 */
export function showJalaliDates(input:HTMLInputElement):void {
  if (decorated.has(input)) return;
  decorated.add(input);

  const initial = read(input);
  if (input.type === 'date') input.type = 'text';
  input.autocomplete = 'off';
  if (!input.placeholder) input.placeholder = '----/--/--';

  Object.defineProperty(input, 'value', {
    configurable: true,
    get: () => jalaliTextToISO(read(input)),
    set: (value:string|null) => write(input, isoToJalaliText(value ?? '')),
  });
  input.value = initial;

  // Forms submit what is shown, so the actual value has to be put into the form data
  const submitActualValue = () => {
    const { form } = input;
    if (!form || ownedForms.has(form)) return;

    ownedForms.add(form);
    form.addEventListener('formdata', ({ formData }) => {
      Array.from(form.elements)
        .filter((element):element is HTMLInputElement => decorated.has(element as HTMLInputElement))
        .filter(({ name, disabled }) => !!name && !disabled)
        .forEach((element) => {
          const values = formData.getAll(element.name).map((value) => (value === read(element) ? element.value : value));
          formData.delete(element.name);
          values.forEach((value) => formData.append(element.name, value));
        });
    });
  };
  submitActualValue();
  input.addEventListener('input', submitActualValue);
  input.addEventListener('change', submitActualValue);

  // A re-rendered page changes the attribute, which untouched inputs show as it is
  new MutationObserver(() => {
    const shown = read(input);
    if (isoToJalaliText(shown) !== shown) write(input, isoToJalaliText(shown));
  }).observe(input, { attributes: true, attributeFilter: ['value'] });
}
