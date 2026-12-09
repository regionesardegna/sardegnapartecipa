Rails.application.config.to_prepare do
  Decidim::CellsPaginateHelper.module_eval do
    def paginate(scope, options = {}, **kwargs, &block)
      merged_options = options.merge(kwargs).merge(views_prefix: nil)
      super(scope, **merged_options, &block)
    end
  end

  [
    Rails.root.join("app/views").to_s,
    Decidim::Core::Engine.root.join("app/views").to_s
  ].each do |view_path|
    unless Decidim::ViewModel.view_paths.map(&:to_s).include?(view_path)
      Decidim::ViewModel.append_view_path(view_path)
    end
  end
end
