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

import { showJalaliDates } from './jalali-date-input';

describe('showJalaliDates', () => {
  let form:HTMLFormElement;
  let input:HTMLInputElement;

  const shown = () => Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value')!.get!.call(input) as string;
  const type = (value:string) => {
    Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value')!.set!.call(input, value);
    input.dispatchEvent(new Event('input'));
  };

  beforeEach(() => {
    document.body.innerHTML = '<form><input type="date" name="due" value="2026-12-25"></form>';
    form = document.querySelector('form')!;
    input = document.querySelector('input')!;
    showJalaliDates(input);
  });

  afterEach(() => { document.body.innerHTML = ''; });

  it('shows the Jalali date while the value remains the ISO date', () => {
    expect(shown()).toEqual('1405/10/04');
    expect(input.value).toEqual('2026-12-25');
  });

  it('accepts ISO dates from code', () => {
    input.value = '2026-03-21';

    expect(shown()).toEqual('1405/01/01');
  });

  it('submits the ISO date of a typed Jalali date', () => {
    type('۱۴۰۵/۰۱/۰۱');

    expect(input.value).toEqual('2026-03-21');
    expect(new FormData(form).get('due')).toEqual('2026-03-21');
  });

  it('submits an emptied date', () => {
    type('');

    expect(new FormData(form).get('due')).toEqual('');
  });
});
