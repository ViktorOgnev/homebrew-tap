class KaitenCli < Formula
  include Language::Python::Virtualenv

  desc "Command-line interface for Kaiten"
  homepage "https://github.com/ViktorOgnev/kaiten-cli"
  url "https://files.pythonhosted.org/packages/35/20/321e7d33f0611631201a600e1d5fa0235e03944a218f3389c87376a74220/kaiten_cli-0.3.6.tar.gz"
  sha256 "9dc2635043a874273cd6c58ed388d1c36560d167ea97e814d0c697ebf277b52e"
  license "MIT"

  depends_on "node"
  depends_on "python@3.15"

  resource "anyio" do
    url "https://files.pythonhosted.org/packages/a1/98/7e457a3b014976887a050561955c0b76e1e7e2d6e27b78ecef2ef80518f2/anyio-4.16.0.tar.gz"
    sha256 "59bb03251907983d1603d27c3087ddb1e93299ea2163adcdba37899a4fb12ffb"
  end

  resource "certifi" do
    url "https://files.pythonhosted.org/packages/51/33/4cd27639502f010084bcef7a2036391dd637439901341ce1a530f36f6e51/certifi-2026.11.20.tar.gz"
    sha256 "af1cb240a8133f105aa52684a3a3258339d7f2fd0bd4e2812698ff5cf5588c4e"
  end

  resource "click" do
    url "https://files.pythonhosted.org/packages/45/37/edbf1b0707709013c0cf2e8317e03d97ed29bf4cac709fe328904ae92a38/click-8.5.1.tar.gz"
    sha256 "9bbfada76703fd1d784b83eea012e3e8c6a001a876543ef104fa56aaaeb072b4"
  end

  resource "h11" do
    url "https://files.pythonhosted.org/packages/01/ee/02a2c011bdab74c6fb3c75474d40b3052059d95df7e73351460c8588d963/h11-0.16.0.tar.gz"
    sha256 "4e35b956cf45792e4caa5885e69fba00bdbc6ffafbfa020300e549b208ee5ff1"
  end

  resource "httpcore" do
    url "https://files.pythonhosted.org/packages/06/94/82699a10bca87a5556c9c59b5963f2d039dbd239f25bc2a63907a05a14cb/httpcore-1.0.9.tar.gz"
    sha256 "6e34463af53fd2ab5d807f399a9b45ea31c3dfa2276f15a2c3f00afff6e176e8"
  end

  resource "httpx" do
    url "https://files.pythonhosted.org/packages/9a/d5/b4d2c4d397b7c0222635cd069098f232fb5cba31f6749e77b339e263b52c/httpx-0.29.0.tar.gz"
    sha256 "700928ee6c1f4213795e67c47eba8f8553639069fea89199f71d654e38edc593"
  end

  resource "idna" do
    url "https://files.pythonhosted.org/packages/7b/f2/49de8a3ad60ecb57466235a74f9446cf644604ae187b9d8bde736ba95a62/idna-3.21.tar.gz"
    sha256 "13c8b14853c5c336eaab526f3390817e9c8fcd8fa175abdd1a7480a5c94f99cb"
  end

  resource "platformdirs" do
    url "https://files.pythonhosted.org/packages/d6/96/549558270586699a271a18b1111482dc3fc39baa0ef61d183e230d2c961d/platformdirs-4.14.9.tar.gz"
    sha256 "c6b188e03ffd4dfe1bf8c4bcb47cd94711af244a9852dbff60297bd753684d5d"
  end

  def install
    cd "js/document-yjs" do
      system "npm", "ci", "--ignore-scripts", "--no-audit", "--no-fund"
      system "npm", "run", "build"
    end
    virtualenv_install_with_resources
  end

  test do
    ENV["KAITEN_DOMAIN"] = ""
    ENV["KAITEN_TOKEN"] = ""
    ENV["KAITEN_CLI_CONFIG_PATH"] = (testpath/"config.json").to_s
    ENV["KAITEN_TRACE_FILE"] = (testpath/"trace.jsonl").to_s
    assert_match version.to_s, shell_output("#{bin}/kaiten --locale ru --version")
    assert_match "--locale", shell_output("#{bin}/kaiten --locale ru --help")
    result = JSON.parse(shell_output("#{bin}/kaiten --locale ru --read-only --json search-tools cards"))
    assert result.fetch("success")
    assert_includes result.fetch("data").map { |tool| tool.fetch("canonical_name") }, "cards.list"
    assert_equal 0, result.fetch("stats").fetch("http_request_count")
    assert_match "gateway", shell_output("#{bin}/kaiten-agent-gateway --help")
    python = libexec/"bin/python"
    source_script = "from kaiten_cli.update_check import detect_install_source; print(detect_install_source())"
    source = shell_output("#{python} -c '#{source_script}'")
    assert_equal "None", source.strip
    helper = libexec/"lib/python3.15/site-packages/kaiten_cli/assets/document_yjs.cjs"
    assert_path_exists helper
    system formula_opt_bin("node")/"node", "--check", helper
    warnings = testpath/"node-warnings.log"
    output = pipe_output(
      "#{formula_opt_bin("node")}/node --redirect-warnings=#{warnings} #{helper} 2>&1", "{}\n", 1
    )
    begin
      result = JSON.parse(output)
    rescue JSON::ParserError
      flunk "Unexpected helper output: #{output}"
    end
    assert_equal "unsupported_schema", result.fetch("code")
    puts warnings.read if warnings.exist?
    shell_output("#{bin}/kaiten --locale ru --json trace summarize --file #{testpath}/trace.jsonl")
  end
end
