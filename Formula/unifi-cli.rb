class UnifiCli < Formula
  desc "CLI for UniFi Network controllers with firewall management"
  homepage "https://github.com/rmu-dev/homebrew-tap"
  url "https://github.com/rmu-dev/homebrew-tap/releases/download/unifi-cli-v0.5.1-r6/unifi-cli-macos-arm64.tar.gz"
  version "0.5.1"
  sha256 "bd42f46c528aec3db3349de9b91b810f9a05feb1ffea28a55f8565df42dc69e3"
  license "MIT"
  revision 6

  depends_on :macos
  depends_on arch: :arm64

  def install
    bin.install "unifi", "unifi-cli"
    prefix.install "LICENSE"
    generate_completions_from_executable(bin/"unifi", "completions")
  end

  test do
    %w[unifi unifi-cli].each do |command|
      assert_match version.to_s, shell_output("#{bin}/#{command} --version")
      system "#{bin}/#{command}", "firewall", "--help"
    end
  end
end
