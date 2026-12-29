// Wide index tables scroll inside their box; this mirrors that scroll in a bar stuck to the bottom of the window
onPageLoad(function() {
  document.querySelectorAll('.index_as_table').forEach(box => {
    const table = box.querySelector('table');
    if (!table) return;

    const bar = document.createElement('div');
    bar.className = 'sticky-scrollbar';
    bar.setAttribute('aria-hidden', 'true');
    const track = bar.appendChild(document.createElement('div'));
    box.after(bar);
    box.classList.add('has-sticky-scrollbar');

    function update() {
      track.style.width = `${box.scrollWidth}px`;
      bar.hidden = box.scrollWidth <= box.clientWidth;
      bar.scrollLeft = box.scrollLeft;
    }

    function mirror(from, to) {
      from.addEventListener('scroll', () => {
        if (to.scrollLeft !== from.scrollLeft) to.scrollLeft = from.scrollLeft;
      });
    }

    mirror(box, bar);
    mirror(bar, box);

    const observer = new ResizeObserver(update);
    observer.observe(box);
    observer.observe(table);
  });
});
