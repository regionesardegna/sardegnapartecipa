# frozen_string_literal: true

Rails.application.config.to_prepare do
  if Decidim.const_defined?(:AuthorCell, false) && Decidim::AuthorCell.superclass != Decidim::ViewModel
    Decidim.send(:remove_const, :AuthorCell)
  end

  load Decidim::Core::Engine.root.join("app/cells/decidim/author_cell.rb").to_s

  if (privacy_spec = Gem.loaded_specs["decidim-privacy"])
    load "#{privacy_spec.full_gem_path}/app/cells/decidim/author_cell.rb"
  end
end
