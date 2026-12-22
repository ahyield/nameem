require "rails_helper"
require "backup/create_backup"

RSpec.describe Backup::CreateBackup do
  subject(:backup) { described_class.new }

  describe "dumping the database" do
    let(:dump_path) { backup.send(:backup_file) }
    let(:arguments) { [] }

    before do
      config = instance_double(ActiveRecord::DatabaseConfigurations::HashConfig,
                               configuration_hash: { database: "demo", username: "app", host: "db", password: "s3cret" })
      allow(ActiveRecord::Base).to receive(:connection_db_config).and_return(config)
    end

    after { FileUtils.rm_f(dump_path) }

    # Stands in for mysqldump: runs a command that prints its environment, and keeps the arguments
    def dump_with(command)
      popen3 = Open3.method(:popen3)
      allow(Open3).to receive(:popen3) do |env, *args, &block|
        arguments.concat(args)
        popen3.call(env, *command, &block)
      end
      backup.send(:create_backup)
    end

    it "connects encrypted and keeps the password out of the arguments" do
      dump_with(["sh", "-c", "printf '%s' \"$MYSQL_PWD\""])

      expect(arguments).to include("mysqldump", "--ssl", "demo")
      expect(arguments.join(" ")).not_to include("s3cret")
      expect(File.read(dump_path)).to eq("s3cret")
    end

    it "raises and leaves no partial dump when it fails" do
      expect { dump_with(["sh", "-c", "echo denied >&2; exit 1"]) }.to raise_error(/Backup failed: denied/)
      expect(File).not_to exist(dump_path)
    end
  end

  describe "compressing the dump" do
    let(:dump_path) { backup.send(:backup_file) }
    let(:gzip_path) { backup.send(:compressed_file) }

    before do
      FileUtils.mkdir_p(File.dirname(dump_path))
      File.write(dump_path, "-- SQL dump\nCREATE TABLE things (id int);\n")
    end

    after { FileUtils.rm_f([dump_path, gzip_path]) }

    it "gzips the dump in place without going through a shell" do
      backup.send(:compress_backup)

      expect(File).to exist(gzip_path)
      expect(File).not_to exist(dump_path)
      expect(Zlib::GzipReader.open(gzip_path, &:read)).to include("CREATE TABLE things")
    end
  end
end
