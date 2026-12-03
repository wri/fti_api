$(document).ready(function() {
  const $picker = $('.column-picker').first();
  const $table = $('table.index_table').first();
  if ($picker.length === 0 || $table.length === 0) return;

  const picker = $picker[0];
  const storageKey = `${$picker.data('page')}-columns`;
  // columns shown until the user changes them; null shows all
  const defaultColumns = $picker.data('defaultColumns');
  const $list = $picker.find('.column-picker__list');
  const chart = window.Chartkick && Chartkick.charts['chart-1'] && Chartkick.charts['chart-1'].chart;

  const columns = new Map();
  $table.find('thead th').each((_idx, th) => {
    const id = (th.className.match(/(?:^|\s)col-(\S+)/) || [])[1];
    const label = th.textContent.trim();
    if (id && label && !['selectable', 'actions'].includes(id) && !columns.has(id)) columns.set(id, label);
  });
  if (columns.size === 0) return $picker.remove();

  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(storageKey)) || {}; } catch (_e) {}
  const isDefault = id => !defaultColumns || defaultColumns.includes(id);

  columns.forEach((label, id) => {
    const $checkbox = $('<input>', { type: 'checkbox', id: `column-picker-${id}`, 'data-column': id });
    $checkbox.prop('checked', typeof saved[id] === 'boolean' ? saved[id] : isDefault(id));
    $('<label>', { class: 'column-picker__item' }).append($checkbox, $('<span>').text(label)).appendTo($list);
  });
  const $checkboxes = $list.find('input');

  // table column and chart series; the chart redraws on update()
  function applyColumn(checkbox) {
    const id = $(checkbox).data('column');
    $table.find(`.col-${id}`).toggleClass('hide', !checkbox.checked);
    const datasetIndex = chart ? chart.data.datasets.findIndex(dataset => dataset.id === id) : -1;
    if (datasetIndex !== -1) chart.setDatasetVisibility(datasetIndex, checkbox.checked);
  }

  function updateCount() {
    $picker.find('.column-picker__count').text(`${$checkboxes.filter(':checked').length}/${$checkboxes.length}`);
  }

  $checkboxes.on('change', function() {
    applyColumn(this);
    if (chart) chart.update();
    saved[$(this).data('column')] = this.checked;
    try { localStorage.setItem(storageKey, JSON.stringify(saved)); } catch (_e) {}
    updateCount();
  });

  function setChecked($boxes, checkedFn) {
    $boxes.each((_idx, elem) => {
      const checked = checkedFn(elem);
      if (elem.checked !== checked) $(elem).prop('checked', checked).trigger('change');
    });
  }

  $picker.on('click', '[data-column-picker]', function() {
    const $visible = $checkboxes.filter((_idx, elem) => !elem.parentElement.hidden);

    switch ($(this).data('columnPicker')) {
      case 'show_all': setChecked($visible, () => true); break;
      case 'hide_all': setChecked($visible, () => false); break;
      case 'reset':
        setChecked($checkboxes, elem => isDefault($(elem).data('column')));
        saved = {};
        try { localStorage.removeItem(storageKey); } catch (_e) {}
        break;
    }
  });

  $picker.find('.column-picker__search')
    .on('input', function() {
      const query = this.value.trim().toLowerCase();
      $list.children().each((_idx, elem) => {
        elem.hidden = !elem.textContent.toLowerCase().includes(query);
      });
    })
    .on('keydown', event => { if (event.key === 'Enter') event.preventDefault(); });

  $picker.on('toggle', () => { if (picker.open) $picker.find('.column-picker__search').trigger('focus'); });

  $(document).on('click keydown', event => {
    if (!picker.open) return;
    if (event.type === 'click' && !picker.contains(event.target)) picker.open = false;
    if (event.key === 'Escape') {
      picker.open = false;
      $picker.find('summary').trigger('focus');
    }
  });

  // legend clicks toggle the matching checkbox, which shows or hides the column and the series
  if (chart) {
    chart.options.plugins.legend.onClick = (_event, legendItem) => {
      const id = chart.data.datasets[legendItem.datasetIndex].id;
      const $checkbox = $checkboxes.filter(`[data-column="${id}"]`);
      if ($checkbox.length) return $checkbox.prop('checked', legendItem.hidden).trigger('change');

      chart.setDatasetVisibility(legendItem.datasetIndex, legendItem.hidden);
      chart.update();
    };
  }

  $checkboxes.each((_idx, elem) => applyColumn(elem));
  if (chart) chart.update();
  updateCount();
});
