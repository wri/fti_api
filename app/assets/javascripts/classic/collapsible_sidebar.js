// The collapsed resources are kept in a cookie, so the page is rendered collapsed (collapsible_sidebar_extension.rb)
onPageLoad(function() {
  const toggle = document.querySelector('.sidebar_toggle_btn');
  if (!toggle) return;

  const content = document.getElementById('active_admin_content');
  const cookie = 'collapsed_sidebars';

  toggle.addEventListener('click', function() {
    const collapsed = content.classList.toggle('collapsed_sidebar');
    const value = document.cookie.match(new RegExp(`(?:^|; )${cookie}=([^;]*)`));
    const resources = new Set(value ? value[1].split('|').filter(Boolean) : []);

    collapsed ? resources.add(toggle.dataset.resource) : resources.delete(toggle.dataset.resource);
    document.cookie = `${cookie}=${[...resources].join('|')}; path=/admin; max-age=31536000; samesite=lax`;
  });
});
