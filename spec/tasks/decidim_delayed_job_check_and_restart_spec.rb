# frozen_string_literal: true

require "rails_helper"
require "rake"

RSpec.describe "Controllo del worker delayed_job" do
  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("delayed_job:check_and_restart")
  end

  let(:task) { Rake::Task["delayed_job:check_and_restart"] }
  let(:receiver) { task.actions.first.binding.receiver }
  let(:pid_file) { Rails.root.join("tmp", "pids", "delayed_job.pid") }

  before do
    allow(File).to receive(:exist?).and_call_original
    allow(File).to receive(:exist?).with(pid_file).and_return(true)
    allow(File).to receive(:read).with(pid_file).and_return("12345")
    allow(Process).to receive(:getpgid).with(12345).and_return(12345)
    allow(receiver).to receive(:`).and_return("")
    allow(receiver).to receive(:system).and_return(true)
    allow(File).to receive(:delete).with(pid_file)
  end

  it "riconosce il worker e non avvia un altro processo" do
    allow(File).to receive(:binread).with("/proc/12345/cmdline").and_return("delayed_job\0")
    expect(receiver).not_to receive(:system)
    expect(File).not_to receive(:delete).with(pid_file)
    task.execute
  end

  it "rimuove il PID di un altro processo e tenta il riavvio" do
    allow(File).to receive(:binread).with("/proc/12345/cmdline").and_return("postgres\0")
    expect(File).to receive(:delete).with(pid_file)
    expect(receiver).to receive(:system).once.and_return(true)
    task.execute
  end

  it "non riavvia quando non può verificare l'identità del processo" do
    allow(File).to receive(:binread).with("/proc/12345/cmdline").and_raise(Errno::EACCES)
    expect(File).not_to receive(:delete).with(pid_file)
    expect(receiver).not_to receive(:system)
    task.execute
  end

  it "non riavvia se un altro worker viene trovato dal controllo secondario" do
    allow(File).to receive(:binread).with("/proc/12345/cmdline").and_return("postgres\0")
    allow(receiver).to receive(:`).and_return("54321 delayed_job\n")
    expect(File).to receive(:delete).with(pid_file)
    expect(receiver).not_to receive(:system)
    task.execute
  end

  it "non riavvia se proc non è accessibile ma il processo esiste" do
    allow(File).to receive(:binread).with("/proc/12345/cmdline").and_raise(Errno::ENOENT)
    expect(File).not_to receive(:delete).with(pid_file)
    expect(receiver).not_to receive(:system)
    task.execute
  end
end