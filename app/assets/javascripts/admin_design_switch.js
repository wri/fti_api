// Switches between the admin designs (AdminDesignHelper): the choice is kept in a cookie the server reads
$(function() {
  document.addEventListener('click', function(event) {
    const link = event.target.closest('[data-admin-design]');
    if (!link) return;

    event.preventDefault();
    document.cookie = `admin_design=${link.dataset.adminDesign}; path=/admin; max-age=31536000; samesite=lax`;
    window.location.reload();
  });
});
