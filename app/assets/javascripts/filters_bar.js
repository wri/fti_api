// Index filters (filters_bar_extension.rb): the "More filters" drawer, and the filters applied from it shown as
// removable chips under the main ones
onPageLoad(function(signal) {
  const form = document.querySelector('#filters_sidebar_section form.filter_form');
  const drawer = form && form.querySelector('.filters-drawer');
  if (!drawer) return;

  const moreButton = form.querySelector('.filters-more-btn');
  const backdrop = form.querySelector('.filters-drawer__backdrop');
  const submit = form.querySelector('input[type=submit]');
  const clearButton = form.querySelector('.clear_filters_btn');
  const fields = [...form.querySelectorAll('.filter_form_field')];

  const isOpen = () => drawer.classList.contains('is-open');

  function setOpen(open) {
    drawer.classList.toggle('is-open', open);
    backdrop.classList.toggle('is-open', open);
    moreButton.setAttribute('aria-expanded', open);
    (open ? drawer : moreButton).focus();
  }

  moreButton.addEventListener('click', () => setOpen(true));
  backdrop.addEventListener('click', () => setOpen(false));
  drawer.querySelector('.filters-drawer__close').addEventListener('click', () => setOpen(false));

  function focusableIn(container) {
    return [...container.querySelectorAll('button, a[href], input:not([type=hidden]), select, [tabindex="0"]')]
      .filter(el => !el.disabled && !el.classList.contains('select2-hidden-accessible') && el.getClientRects().length > 0);
  }

  // Capture phase, so an Escape that closes a select2 dropdown or a date picker leaves the drawer open
  document.addEventListener('keydown', event => {
    if (!isOpen()) return;

    if (event.key === 'Escape' && !document.querySelector('.select2-container--open') && !$('#ui-datepicker-div').is(':visible')) {
      setOpen(false);
    } else if (event.key === 'Tab' && drawer.contains(document.activeElement)) {
      const focusable = focusableIn(drawer);
      const first = focusable[0];
      const last = focusable[focusable.length - 1];
      if (event.shiftKey && (document.activeElement === first || document.activeElement === drawer)) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    }
  }, { capture: true, signal });

  const selectedTexts = select =>
    [...select.selectedOptions].filter(option => option.value !== '').map(option => option.text.trim());
  const summarize = values => (values.length > 2 ? `${values.slice(0, 2).join(', ')} +${values.length - 2}` : values.join(', '));

  // The applied value of a filter field as text, null when it is empty
  function describe(field) {
    const inputs = [...field.querySelectorAll('input[name^="q["], select[name^="q["]')].filter(input => input.type !== 'hidden');
    if (inputs.length === 0) return null;

    if (field.matches('.filter_date_range, .filter_numeric_range_filter')) {
      const [from, to] = inputs.map(input => input.value.trim());
      if (from && to) return `${from} – ${to}`;
      if (from) return `≥ ${from}`;
      if (to) return `≤ ${to}`;
      return null;
    }

    if (field.matches('.select_and_search')) {
      const textInput = inputs.find(input => input.tagName === 'INPUT');
      const value = textInput && textInput.value.trim();
      if (!value) return null;
      const predicate = field.querySelector('select:not([name^="q["])');
      return predicate && predicate.selectedIndex > 0 ? `${predicate.selectedOptions[0].text.trim().toLowerCase()} ${value}` : value;
    }

    const selects = inputs.filter(input => input.tagName === 'SELECT');
    const values = selects.length ? selects.flatMap(selectedTexts) : inputs.map(input => input.value.trim()).filter(Boolean);
    if (values.length === 0) return null;
    return selects.length ? summarize(values) : values.join(', ');
  }

  function clearField(field) {
    field.querySelectorAll('input[name^="q["]:not([type=hidden])').forEach(input => { input.value = ''; });
    field.querySelectorAll('select[name^="q["]').forEach(select => { select.selectedIndex = -1; });
  }

  // The last applied filter goes through Clear filters, as FilterSaver restores the saved filters on an empty search
  function removeFilter(field) {
    const othersApplied = fields.some(other => other !== field && describe(other) !== null);
    if (!othersApplied && clearButton) {
      clearButton.click();
    } else {
      clearField(field);
      form.requestSubmit(submit);
    }
  }

  const applied = fields
    .filter(field => drawer.contains(field))
    .map(field => ({ field, value: describe(field) }))
    .filter(({ value }) => value !== null);
  if (applied.length === 0) return;

  const count = document.createElement('span');
  count.className = 'filters-count';
  count.textContent = applied.length;
  moreButton.append(count);

  const chips = document.createElement('div');
  chips.className = 'active-filters';
  applied.forEach(({ field, value }) => {
    const fieldLabel = field.querySelector('label');
    const label = fieldLabel ? fieldLabel.textContent.trim() : '';
    const chip = document.createElement('span');
    chip.className = 'active-filter';

    const labelEl = document.createElement('span');
    labelEl.className = 'active-filter__label';
    labelEl.textContent = `${label}:`;

    const valueEl = document.createElement('span');
    valueEl.className = 'active-filter__value';
    valueEl.textContent = value;
    valueEl.title = value;

    const remove = document.createElement('button');
    remove.type = 'button';
    remove.className = 'active-filter__remove';
    remove.textContent = '×';
    remove.title = `${drawer.dataset.removeLabel}: ${label}`;
    remove.setAttribute('aria-label', remove.title);
    remove.addEventListener('click', () => removeFilter(field));

    chip.append(labelEl, valueEl, remove);
    chips.append(chip);
  });
  form.querySelector(':scope > .buttons').after(chips);
});
