import Flutter
import UIKit
import app_links

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    self.scene(scene, openURLContexts: connectionOptions.urlContexts)
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    for context in URLContexts {
      AppLinks.shared.handleLink(url: materializedFileUrl(context.url))
    }
  }

  private func materializedFileUrl(_ url: URL) -> URL {
    guard url.isFileURL else {
      return url
    }

    let needsSecurityScope = url.startAccessingSecurityScopedResource()
    defer {
      if needsSecurityScope {
        url.stopAccessingSecurityScopedResource()
      }
    }

    do {
      let destination = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString)
        .appendingPathExtension(url.pathExtension)
      try? FileManager.default.removeItem(at: destination)
      try FileManager.default.copyItem(at: url, to: destination)
      return destination
    } catch {
      return url
    }
  }
}
