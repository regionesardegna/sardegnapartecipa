# frozen_string_literal: true

# Copyright (C) 2026 Sardegna IT
#
# This program is free software: you can redistribute it and/or modify it under the terms of the GNU Affero General Public License as published by the Free Software Fo>
#
# This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTI>
#
# You should have received a copy of the GNU Affero General Public License along with this program. If not, see <https://www.gnu.org/licenses/>
#
# Modificato per gestire correttamente il tracciamento del logout

require 'uri'
require 'erb'

module Decidim
  module Spid
    class SessionsController < ::Decidim::Devise::SessionsController
    
    include ERB::Util

      def destroy
        if session.delete("decidim-cie.signed_in")
          cie_tenant = session["tenant-cie-name"] || session[:"tenant-cie-name"] || current_organization.enabled_omniauth_providers.dig(:cie, :tenant_name)
          cie_uid = (cie_tenant.present? && (session["#{cie_tenant}-uid"] || session[:"#{cie_tenant}-uid"])) || session["cie-uid"] || session[:"cie-uid"]
          i = current_user.identities.find_by(uid: cie_uid) rescue nil
          if i
            extra_data = {
              resource: {
                title: I18n.t("decidim.admin_log.identity.providers.cie", default: "CIE")
              },
              timestamp_utc: Time.now.utc.iso8601(3),
              saml_transaction_id: session["saml_transaction_id"]
            }
            Decidim::ActionLogger.log(:logout, current_user, i, nil, extra_data)
          end
          redirect_to decidim_cie.public_send("user_#{current_organization.enabled_omniauth_providers.dig(:cie, :tenant_name)}_omniauth_spslo_url")
        elsif session.delete("decidim-spid.signed_in")
          spid_tenant = session["tenant-spid-name"] || session[:"tenant-spid-name"] || current_organization.enabled_omniauth_providers.dig(:spid, :tenant_name)
          spid_uid = (spid_tenant.present? && (session["#{spid_tenant}-uid"] || session[:"#{spid_tenant}-uid"])) || session["spid-uid"] || session[:"spid-uid"]
          i = current_user.identities.find_by(uid: spid_uid) rescue nil
          if i
            extra_data = {
              resource: {
                title: I18n.t("decidim.admin_log.identity.providers.spid", default: "SPID")
              },
              timestamp_utc: Time.now.utc.iso8601(3),
              saml_transaction_id: session["saml_transaction_id"]
            }
            Decidim::ActionLogger.log(:logout, current_user, i, nil, extra_data)
          end
          redirect_to decidim_spid.public_send("user_#{current_organization.enabled_omniauth_providers.dig(:spid, :tenant_name)}_omniauth_spslo_url")        
        else
          super
        end
      end

      def slo_callback
        set_flash_message! :notice, :signed_out
        current_user.invalidate_all_sessions!
        return redirect_to(decidim.new_user_session_path) if current_organization.force_users_to_authenticate_before_access_organization

        redirect_to params[:path] || decidim.root_path
      end

      def tenant
        @tenant ||= begin
                      name = session["tenant-spid-name"]
                      raise "Invalid SPID tenant" unless name

                      tenant = Decidim::Spid.tenants.find { |t| t.name == name }
                      raise "Unknown SPID tenant: #{name}" unless tenant

                      tenant
                    end
      end

    end
  end
end
