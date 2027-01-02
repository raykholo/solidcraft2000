# The Homebrew cask. mac/cask.sh writes it with the version and the SHA-256 of
# the disk image that was just built.
cask "solidcraft2000" do
  version "@VERSION@"
  sha256 "@SHA256@"

  url "https://github.com/raykholo/solidcraft2000/releases/download/v#{version}/SolidCraft2000-#{version}-macos-universal.dmg"
  name "SolidCraft 2000"
  desc "Small parametric CAD program that looks like it's from 2000, and a parody"
  homepage "https://github.com/raykholo/solidcraft2000"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :big_sur"

  app "SolidCraft 2000.app"

  zap trash: [
    "~/Library/Application Support/SolidCraft 2000",
    "~/Library/Preferences/io.github.raykholo.solidcraft2000.plist",
    "~/Library/Saved Application State/io.github.raykholo.solidcraft2000.savedState",
  ]

  caveats <<~EOS
    The first time, macOS asks about an app it doesn't know. Open it once, then
    System Settings > Privacy & Security > Open Anyway.
  EOS
end
