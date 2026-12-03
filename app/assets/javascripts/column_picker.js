$(document).ready(function() {
  const $picker = $('.column-picker').first();
  const $table = $('table.index_table').first();
  if ($picker.length === 0 || $table.length === 0) return;

  const localStorageKey = `${$picker.data('page')}-columns`;
  // columns shown until the user changes them; null shows all
  const defaultColumns = $picker.data('defaultColumns');
  const $list = $picker.find('.column-picker__list');

  const columns = [];
  $table.find('thead th').each((_idx, th) => {
    const match = th.className.match(/(?:^|\s)col-(\S+)/);
    const label = $(th).text().trim();
    if (!match || label === '' || ['selectable', 'actions'].includes(match[1])) return;
    if (columns.some(column => column.id === match[1])) return;
    columns.push({ id: match[1], label: label });
  });

  if (columns.length === 0) {
    $picker.remove();
    $('.column-picker-container').remove();
    return;
  }

  const defaults = {};
  columns.forEach(({ id, label }) => {
    defaults[id] = !defaultColumns || defaultColumns.includes(id);
    const $checkbox = $('<input>', { type: 'checkbox', id: `column-picker-${id}`, 'data-column': id });
    $('<label>', { class: 'column-picker__item' }).append($checkbox, $('<span>').text(label)).appendTo($list);
  });

  const $checkboxes = $list.find('input[type=checkbox]');
  const checkboxFor = id => $checkboxes.filter(`[data-column="${id}"]`);

  const $tableTools = $('.table_tools').first();
  if ($tableTools.length) {
    const $batchActions = $tableTools.children('.batch_actions_selector');
    $batchActions.length ? $picker.insertAfter($batchActions) : $picker.prependTo($tableTools);
    $('.column-picker-container').remove();
  }

  function readSaved() {
    try {
      return JSON.parse(localStorage.getItem(localStorageKey) || '{}');
    } catch (_e) {
      return {};
    }
  }

  function save(id, checked) {
    try {
      localStorage.setItem(localStorageKey, JSON.stringify({ ...readSaved(), [id]: checked }));
    } catch (_e) {}
  }

  function chart() {
    return window.Chartkick && Chartkick.charts['chart-1'] && Chartkick.charts['chart-1'].chart;
  }

  function updateChart(id, checked) {
    const c = chart();
    if (!c) return;

    const datasetIndex = c.data.datasets.findIndex(dataset => dataset.id === id);
    if (datasetIndex === -1) return;

    const legendItem = c.legend.legendItems.find(item => item.datasetIndex === datasetIndex);
    if (legendItem) legendItem.hidden = !checked;
    checked ? c.show(datasetIndex) : c.hide(datasetIndex);
  }

  function updateCount() {
    $picker.find('.column-picker__count').text(`${$checkboxes.filter(':checked').length}/${$checkboxes.length}`);
  }

  function applyColumn(id, checked) {
    $table.find(`.col-${id}`).toggleClass('hide', !checked);
  }

  $checkboxes.on('change', function() {
    const id = $(this).data('column');
    applyColumn(id, this.checked);
    save(id, this.checked);
    updateChart(id, this.checked);
    updateCount();
  });

  function setChecked($boxes, checkedFn) {
    $boxes.each((_idx, elem) => {
      const checked = checkedFn(elem);
      if (elem.checked !== checked) $(elem).prop('checked', checked).trigger('change');
    });
  }

  $picker.on('click', '[data-column-picker]', function() {
    const $visible = $checkboxes.filter((_idx, elem) => !elem.closest('.column-picker__item').hidden);

    switch ($(this).data('columnPicker')) {
      case 'show_all': setChecked($visible, () => true); break;
      case 'hide_all': setChecked($visible, () => false); break;
      case 'reset':
        setChecked($checkboxes, elem => defaults[$(elem).data('column')]);
        try { localStorage.removeItem(localStorageKey); } catch (_e) {}
        break;
    }
  });

  $picker.find('.column-picker__search')
    .on('input', function() {
      const query = this.value.trim().toLowerCase();
      $list.children().each((_idx, elem) => {
        elem.hidden = query !== '' && !elem.textContent.toLowerCase().includes(query);
      });
    })
    .on('keydown', function(event) {
      if (event.key === 'Enter') event.preventDefault();
    });

  $picker.on('toggle', function() {
    if (this.open) $picker.find('.column-picker__search').trigger('focus');
  });

  $(document).on('click', function(event) {
    if ($picker.prop('open') && !$picker[0].contains(event.target)) $picker.prop('open', false);
  });

  $(document).on('keydown', function(event) {
    if (event.key === 'Escape' && $picker.prop('open')) {
      $picker.prop('open', false);
      $picker.find('summary').trigger('focus');
    }
  });

  const saved = readSaved();
  $checkboxes.each((_idx, elem) => {
    const id = $(elem).data('column');
    const checked = typeof saved[id] === 'boolean' ? saved[id] : defaults[$(elem).data('column')];
    elem.checked = checked;
    applyColumn(id, checked);
    updateChart(id, checked);
  });
  updateCount();

  setTimeout(function() {
    const c = chart();
    if (!c) return;

    const oldOnClick = c.legend.options.onClick;
    c.legend.options.onClick = function(e, legendItem, legend) {
      const id = c.data.datasets[legendItem.datasetIndex].id;
      const checked = legendItem.hidden;

      checkboxFor(id).prop('checked', checked);
      applyColumn(id, checked);
      save(id, checked);
      updateCount();
      oldOnClick.apply(this, [e, legendItem, legend]);
    };
  }, 1000);
});
