# The source of this file is packaging/homebrew/hyperbox.rb in https://github.com/LK-IT-Solutions/LK-Mail.
# packaging/publish-manifest.sh sets the version and the checksums for a release.
cask "hyperbox" do
  arch arm: "arm64", intel: "x86_64"

  version "@VERSION@"
  sha256 arm:   "@SHA_macos-arm64@",
         intel: "@SHA_macos-x86_64@"

  url "https://github.com/LK-IT-Solutions/LK-Mail/releases/download/v#{version}/LKMail-#{version}-macos-#{arch}.dmg"
  name "LK Mail"
  desc "Hyper fast email client for the modern human, written in Rust"
  homepage "https://hyperbox.email/"

  livecheck do
    url :url
    strategy :github_latest
  end

  # The app updates itself (Velopack).
  auto_updates true
  depends_on macos: :sequoia

  app "LKMail.app"

  zap trash: [
    "~/.lk-mail",
    "~/Library/Saved Application State/io.github.lk_it_solutions.LKMail.savedState",
  ]

  caveats <<~EOS
    LK Mail is not yet notarized by Apple. The first time you open it, macOS stops it:
    open System Settings > Privacy & Security and click "Open Anyway".
    See https://github.com/LK-IT-Solutions/LK-Mail/blob/main/docs/install.md
  EOS
end
