# frozen_string_literal: true

#
# Copyright (C) 2026 Sardegna IT
#
# This program is free software: you can redistribute it and/or modify it under the terms of the GNU Affero General Public License as published by the Free Software Foundation, version 3.
# 
# This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License along with this program. If not, see <https://www.gnu.org/licenses/>
#
# Modificata per impostare la visualizzazione grid nelle proposte 


module Decidim
  module Proposals
    class ProposalGCell < Decidim::CardGCell
      delegate :component_settings, to: :controller

      alias proposal model

      def title
        present(proposal).title(html_escape: true)
      end

      def has_image?
        model.photo.present?
      end

      def resource_image_url
        model.photo&.thumbnail_url
      end

      private

      def metadata_cell
        "decidim/proposals/proposal_metadata"
      end

      def cache_hash
        @cache_hash ||= begin
          hash = []
          hash << I18n.locale.to_s
          hash << self.class.name.demodulize.underscore
          hash << model.cache_key_with_version
          hash << model.proposal_votes_count
          hash << model.endorsements_count
          hash << model.comments_count
          hash << Digest::MD5.hexdigest(model.component.cache_key_with_version)
          hash << model.photo&.cache_key_with_version.to_s
          hash << (options[:show_space] ? 1 : 0)
          hash << model.follows_count
          hash << Digest::MD5.hexdigest(model.authors.map(&:cache_key_with_version).to_s)
          hash << (model.must_render_translation?(model.organization) ? 1 : 0) if model.respond_to?(:must_render_translation?)
          hash << model.component.participatory_space.active_step.id if model.component.participatory_space.try(:active_step)

          hash.join(Decidim.cache_key_separator)
        end
      end
    end
  end
end