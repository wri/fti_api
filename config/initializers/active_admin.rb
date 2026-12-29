# frozen_string_literal: true

ActiveAdmin.setup do |config|
  # == Site Title
  #
  # Set the title that is displayed on the main layout
  # for each of the active admin pages.
  #
  config.site_title = "OTP Backoffice"

  # Set the link url for the title. For example, to take
  # users to your main site. Defaults to no link.
  #
  # config.site_title_link = "/"

  # Set an optional image to be displayed for the header
  # instead of a string (overrides :site_title)
  #
  # Note: Aim for an image that's 21px high so it fits in the header.
  #
  # config.site_title_image = "logo.png"

  # == Default Namespace
  #
  # Set the default namespace each administration resource
  # will be added to.
  #
  # eg:
  #   config.default_namespace = :hello_world
  #
  # This will create resources in the HelloWorld module and
  # will namespace routes to /hello_world/*
  #
  # To set no namespace by default, use:
  #   config.default_namespace = false
  #
  # Default:
  # config.default_namespace = :admin
  #
  # You can customize the settings for each namespace by using
  # a namespace block. For example, to change the site title
  # within a namespace:
  #
  #   config.namespace :admin do |admin|
  #     admin.site_title = "Custom Admin Title"
  #   end
  #
  # This will ONLY change the title for the admin section. Other
  # namespaces will continue to use the main "site_title" configuration.

  # == User Authentication
  #
  # Active Admin will automatically call an authentication
  # method in a before filter of all controller actions to
  # ensure that there is a currently logged in admin user.
  #
  # This setting changes the method which Active Admin calls
  # within the application controller.
  config.authentication_method = :authenticate_user!

  # == User Authorization
  #
  # Active Admin will automatically call an authorization
  # method in a before filter of all controller actions to
  # ensure that there is a user with proper rights. You can use
  # CanCanAdapter or make your own. Please refer to documentation.
  config.authorization_adapter = ActiveAdmin::CanCanAdapter

  # You can customize your CanCan Ability class name here.
  # config.cancan_ability_class = "Ability"

  # You can specify a method to be called on unauthorized access.
  # This is necessary in order to prevent a redirect loop which happens
  # because, by default, user gets redirected to Dashboard. If user
  # doesn't have access to Dashboard, he'll end up in a redirect loop.
  # Method provided here should be defined in application_controller.rb.
  config.on_unauthorized_access = :access_denied

  # == Current User
  #
  # Active Admin will associate actions with the current
  # user performing them.
  #
  # This setting changes the method which Active Admin calls
  # (within the application controller) to return the currently logged in user.
  config.current_user_method = :current_user

  # == Logging Out
  #
  # Active Admin displays a logout link on each screen. These
  # settings configure the location and method used for the link.
  #
  # This setting changes the path where the link points to. If it's
  # a string, the strings is used as the path. If it's a Symbol, we
  # will call the method to return the path.
  #
  # Default:
  config.logout_link_path = :destroy_user_session_path

  # This setting changes the http method used when rendering the
  # link. For example :get, :delete, :put, etc..
  #
  # Default:
  # config.logout_link_method = :get

  # == Root
  #
  # Set the action to call for the root path. You can set different
  # roots for each namespace.
  #
  # Default:
  # config.root_to = 'dashboard#index'

  # == Admin Comments
  #
  # This allows your users to comment on any resource registered with Active Admin.
  #
  # You can completely disable comments:
  config.comments = false
  #
  # You can change the name under which comments are registered:
  # config.comments_registration_name = 'AdminComment'
  #
  # You can change the order for the comments and you can change the column
  # to be used for ordering:
  # config.comments_order = 'created_at ASC'
  #
  # You can disable the menu item for the comments index page:
  config.comments_menu = false
  #
  # You can customize the comment menu:
  # config.comments_menu = { parent: 'Admin', priority: 1 }

  # == Batch Actions
  #
  # Enable and disable Batch Actions
  #
  # opt in per resource: batch actions need selectable_column in its index
  config.batch_actions = false

  # == Controller Filters
  #
  # You can add before, after and around filters to all of your
  # Active Admin resources and pages from here.
  #
  # config.before_action :do_something_awesome

  # Set default locale for active admin
  def set_admin_locale
    return I18n.locale = params[:locale] if params[:locale] && params[:format] == "csv"

    super
  end

  # == Attribute Filters
  #
  # You can exclude possibly sensitive model attributes from being displayed,
  # added to forms, or exported by default by ActiveAdmin
  #
  config.filter_attributes = [:encrypted_password, :password, :password_confirmation]

  # == Localize Date/Time Format
  #
  # Set the localize format to display dates and times.
  # To understand how to localize your app with I18n, read more at
  # https://guides.rubyonrails.org/i18n.html
  #
  # You can run `bin/rails runner 'puts I18n.t("date.formats")'` to see the
  # available formats in your application.
  #
  config.localize_format = :long

  # == Setting a Favicon
  #
  # config.favicon = 'favicon.ico'

  # == Meta Tags
  #
  # Add additional meta tags to the head element of active admin pages.
  #
  # Add tags to all pages logged in users see:
  #   config.meta_tags = { author: 'My Company' }
  config.meta_tags = {
    "viewport" => "width=device-width, initial-scale=1",
    "turbo-cache-control" => "no-cache",
    "turbo-prefetch" => "false"
  }

  # By default, sign up/sign in/recover password pages are excluded
  # from showing up in search engine results by adding a robots meta
  # tag. You can reset the hash of meta tags included in logged out
  # pages:
  #   config.meta_tags_for_logged_out_pages = {}
  config.meta_tags_for_logged_out_pages = {robots: "noindex, nofollow", viewport: "width=device-width, initial-scale=1"}

  # == Removing Breadcrumbs
  #
  # Breadcrumbs are enabled by default. You can customize them for individual
  # resources or you can disable them globally from here.
  #
  # config.breadcrumb = false

  # == Create Another Checkbox
  #
  # Create another checkbox is disabled by default. You can customize it for individual
  # resources or you can enable them globally from here.
  #
  # config.create_another = true

  # == Register Stylesheets & Javascripts
  #
  # We recommend using the built in Active Admin layout and loading
  # up your own stylesheets / javascripts to customize the look
  # and feel.
  #
  # To load a stylesheet:
  #   config.register_stylesheet 'my_stylesheet.css'
  #
  # You can provide an options hash for more control, which is passed along to stylesheet_link_tag():
  #   config.register_stylesheet 'my_print_stylesheet.css', media: :print
  #
  # To load a javascript file:
  #   config.register_javascript 'my_javascript.js'
  config.clear_stylesheets!
  config.clear_javascripts!
  config.register_stylesheet "active_admin.css", media: "all", "data-turbo-track": "reload"
  config.register_javascript "active_admin.js", "data-turbo-track": "reload"
  config.register_javascript "turbo.min.js", type: "module", "data-turbo-track": "reload"

  # == CSV options
  #
  # Set the CSV builder separator
  # config.csv_options = { col_sep: ';' }
  #
  # Force the use of quotes
  # config.csv_options = { force_quotes: true }

  # == Menu System
  #
  # You can add a navigation menu to be used in your application, or configure a provided menu
  #
  # To change the default utility navigation to show a link to your website & a logout btn
  #
  #   config.namespace :admin do |admin|
  #     admin.build_menu :utility_navigation do |menu|
  #       menu.add label: "My Great Website", url: "http://www.mygreatwebsite.com", html_options: { target: :blank }
  #       admin.add_logout_button_to_menu menu
  #     end
  #   end
  #
  # If you wanted to add a static menu item to the default menu provided:
  #
  #   config.namespace :admin do |admin|
  #     admin.build_menu :default do |menu|
  #       menu.add label: "My Great Website", url: "http://www.mygreatwebsite.com", html_options: { target: :blank }
  #     end
  #   end

  # == Download Links
  #
  # You can disable download links on resource listing pages,
  # or customize the formats shown per namespace/globally
  #
  # To disable/customize for the :admin namespace:
  #
  #   config.namespace :admin do |admin|
  #
  #     # Disable the links entirely
  #     admin.download_links = false
  #
  #     # Only show XML & PDF options
  #     admin.download_links = [:xml, :pdf]
  #
  #     # Enable/disable the links based on block
  #     #   (for example, with cancan)
  #     admin.download_links = proc { can?(:view_download_links) }
  #
  #   end

  config.namespace :admin do |admin|
    admin.download_links = [:csv, :json]
    admin.cancan_ability_class = "BackofficeAbility"
  end

  # == Pagination
  #
  # Pagination is enabled by default for all resources.
  # You can control the default per page count for all resources here.
  #
  # config.default_per_page = 30
  #
  # You can control the max per page count too.
  #
  # config.max_per_page = 10_000

  # == Filters
  #
  # By default the index screen includes a "Filters" sidebar on the right
  # hand side with a filter for each attribute of the registered model.
  # You can enable or disable them for all resources here.
  #
  # config.filters = true
  #
  # By default the filters include associations in a select, which means
  # that every record will be loaded for each association (up
  # to the value of config.maximum_association_filter_arity).
  # You can enabled or disable the inclusion
  # of those filters by default here.
  #
  # config.include_default_association_filters = true
  # config.maximum_association_filter_arity = 256 # default value of :unlimited will change to 256 in a future version
  # config.filter_columns_for_large_association = [
  #    :display_name,
  #    :full_name,
  #    :name,
  #    :username,
  #    :login,
  #    :title,
  #    :email,
  #  ]
  # config.filter_method_for_large_association = '_starts_with'

  # == Head
  #
  # You can add your own content to the site head like analytics. Make sure
  # you only pass content you trust.
  #
  # rubocop:disable Rails/OutputSafety
  config.head = <<~HTML
    <script
     src="https://browser.sentry-cdn.com/7.45.0/bundle.min.js"
     integrity="sha384-eB2/mQAt3oY62hGYFXiPg18greyp8WT/GvKHlsvdYbvSxBRGEhBqEX8L7giHxzvp"
     crossorigin="anonymous"
    ></script>
  HTML
    .html_safe
  # rubocop:enable Rails/OutputSafety

  # == Footer
  #
  # By default, the footer shows the current Active Admin version. You can
  # override the content of the footer here.
  #
  # config.footer = 'my custom footer text'

  # == Sorting
  #
  # By default ActiveAdmin::OrderClause is used for sorting logic
  # You can inherit it with own class and inject it for all resources
  #
  # config.order_clause = MyOrderClause

  # == Webpacker
  #
  # By default, Active Admin uses Sprocket's asset pipeline.
  # You can switch to using Webpacker here.
  #
  # config.webpacker = true

  config.before_action do
    if params[:locale] && params[:format] == "csv"
      I18n.locale = params[:locale]
    else
      set_admin_locale
    end
  end
end

ActiveAdmin.before_load do |app|
  ActiveAdmin::ResourceController.prepend ActiveAdmin::ReauthorizeOnSaveExtension
  ActiveAdmin::Views::Pages::Show.prepend ActiveAdmin::PaperTrail::ShowPageExtension
  ActiveAdmin::ResourceDSL.include ActiveAdmin::DependentFiltersExtension
  ActiveAdmin::ResourceDSL.include ActiveAdmin::IndexChartExtension::DSL
  ActiveAdmin::Resource.include ActiveAdmin::IndexChartExtension::Resource
  ActiveAdmin::Views::Pages::Index.prepend ActiveAdmin::IndexChartExtension::IndexPage
  ActiveAdmin::ResourceDSL.include ActiveAdmin::ColumnPickerExtension::DSL
  ActiveAdmin::Resource.include ActiveAdmin::ColumnPickerExtension::Resource
  ActiveAdmin::Views::Pages::Index.prepend ActiveAdmin::ColumnPickerExtension::IndexPage
  ActiveAdmin::Views::Scopes.prepend ActiveAdmin::ScopeMoreExtension
  ActiveAdmin::DSL.include ActiveAdmin::Paranoia::DSLExtension
  ActiveAdmin::Views::IndexAsTable::IndexTableFor.prepend ActiveAdmin::Paranoia::IndexTableForExtension
  ActiveAdmin::Views::AttributesTable.prepend ActiveAdmin::Translations::TranslatedRowExtension
  ActiveAdmin::Views::Pages::Base.prepend ActiveAdmin::FontPreloadExtension
  ActiveAdmin::Views::Pages::Base.prepend ActiveAdmin::FlashToastsExtension
  ActiveAdmin::Views::Pages::Base.prepend ActiveAdmin::AdminDesignExtension
  ActiveAdmin::Views::Pages::Base.prepend ActiveAdmin::CollapsibleSidebarExtension
  ActiveAdmin::Views::Pages::Base.prepend ActiveAdmin::SidebarFirstExtension
  ActiveAdmin::Filters::ViewHelper.prepend ActiveAdmin::FiltersBarExtension
  ActiveAdmin::Filters::ActiveSidebar.prepend ActiveAdmin::ClassicActiveSidebarExtension
  ActiveAdmin::Views::ActiveFiltersSidebarContent.prepend ActiveAdmin::ActiveFiltersSidebarExtension
  ActiveAdmin::Inputs::Filters::Base.prepend ActiveAdmin::FilterPlaceholdersExtension
  ActiveAdmin::Views::IndexAsTable::IndexTableFor.prepend ActiveAdmin::CellClampExtension
  ActiveAdmin::ViewHelpers::DisplayHelper.prepend ActiveAdmin::EnumFormatExtension
  ActiveAdminAddons::TagBuilder.prepend ActiveAdmin::TagLabelExtension
end

ActiveAdmin.after_load do |app|
  app.view_factory.register header: CustomAdminHeader
end

# activeadmin_addons update in 1.10 introduced a bug where it raises Formtastic::UnsupportedEnumCollection for multiple selects with enum values
# not sure why it should be raising not supported but it works so for me it's supported just fine
# https://github.com/platanus/activeadmin_addons/pull/442/files#diff-811ca221eee9c4866653114961ac21bcd0398557bb402c60f149be506c385a8eR3
class ActiveAdmin::Inputs::Filters::SelectInput
  def initialize(*)
    super
  rescue Formtastic::UnsupportedEnumCollection
  end
end

# Modifies the display of the CSVs so that it shows on to download an English and a French versions.
module ActiveAdmin::ViewHelpers::DownloadFormatLinksHelper
  def build_download_format_links(formats = self.class.formats)
    params = request.query_parameters.except :format, :commit

    div class: "download_links" do
      span I18n.t("active_admin.download")
      formats.each do |format|
        if format == :csv
          a "CSV EN", href: url_for(params: params.merge!(locale: "en"), format: :csv)
        else
          a "CSV FR", href: url_for(params: params.merge!(locale: "fr"), format: :csv)
        end
      end
    end
  end
end
