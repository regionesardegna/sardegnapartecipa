# frozen_string_literal: true

require "rails_helper"
require "rake"

RSpec.describe "Task delle metriche" do
  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("decidim:metrics:all")
  end

  let(:organization) { double("organizzazione", id: 42, name: { "it" => "Organizzazione" }, default_locale: :it) }
  let(:manifest) { double("metrica", manager_class: "Gestore") }
  let(:registry) { double("registro") }
  let(:day) { Date.current.to_s }

  before do
    allow(Decidim::Organization).to receive(:find_each).and_yield(organization)
    allow(Decidim).to receive(:metrics_registry).and_return(registry)
    allow(registry).to receive(:all).and_return([manifest])
    allow(registry).to receive(:for).with("metrica").and_return(manifest)
    allow(Rails.logger).to receive(:info)
  end

  %w[all one rebuild].each do |name|
    it "esegue una sola volta e in modo sincrono il task #{name}" do
      task = Rake::Task["decidim:metrics:#{name}"]
      arguments = name == "all" ? [day] : ["metrica", day]
      expect(Decidim::MetricJob).to receive(:perform_now).once.with("Gestore", 42, day)
      expect(Decidim::MetricJob).not_to receive(:perform_later)

      task.execute(Rake::TaskArguments.new(task.arg_names, arguments))
    end
  end

  it "mostra una sola volta l'elenco delle metriche" do
    allow(manifest).to receive(:[]).with(:metric_name).and_return("metrica")
    expect { Rake::Task["decidim:metrics:list"].execute }.to output("metrica\n").to_stdout
  end
end