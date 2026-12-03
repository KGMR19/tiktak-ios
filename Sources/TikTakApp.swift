import SwiftUI
import AVKit

struct VideoItem: Identifiable {
    let id = UUID()
    let author: String
    let caption: String
    let color: Color
    let videoURL: URL?
}

@main
struct TikTakApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @State private var posts = [
        VideoItem(
            author: "@tiktak_dev",
            caption: "Первый запуск open-source мода tiktak!",
            color: .indigo,
            videoURL: URL(string: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4")
        ),
        VideoItem(
            author: "@swiftui_lab",
            caption: "Свайпай вверх для следующего ролика",
            color: .teal,
            videoURL: URL(string: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4")
        ),
        VideoItem(
            author: "@ios_builder",
            caption: "Собрано через GitHub Actions без Mac и WSL",
            color: .purple,
            videoURL: nil
        )
    ]

    var body: some View {
        GeometryReader { geo in
            TabView {
                ForEach(posts) { post in
                    VideoCardView(post: post)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .rotationEffect(.degrees(90))
                }
            }
            .frame(width: geo.size.height, height: geo.size.width)
            .rotationEffect(.degrees(-90), anchor: .topLeading)
            .offset(y: geo.size.height)
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .ignoresSafeArea()
        .background(Color.black)
    }
}

struct VideoCardView: View {
    let post: VideoItem
    @State private var liked = false
    @State private var likesCount = Int.random(in: 120...980)

    var body: some View {
        ZStack {
            LinearGradient(colors: [post.color.opacity(0.8), .black], startPoint: .top, endPoint: .bottom)

            if let url = post.videoURL {
                AutoVideoPlayer(url: url)
            } else {
                Text("tiktak")
                    .font(.system(size: 48, weight: .black, design: .rounded))
                    .foregroundStyle(.white.opacity(0.3))
            }

            VStack {
                Spacer()
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(post.author)
                            .font(.headline)
                            .foregroundColor(.white)
                        Text(post.caption)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    Spacer()
                    VStack(spacing: 20) {
                        Button {
                            liked.toggle()
                            likesCount += liked ? 1 : -1
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: liked ? "heart.fill" : "heart")
                                    .font(.system(size: 32))
                                    .foregroundColor(liked ? .red : .white)
                                Text("\(likesCount)")
                                    .font(.caption)
                                    .foregroundColor(.white)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 48)
            }
        }
    }
}

struct AutoVideoPlayer: View {
    let url: URL
    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .onAppear {
                let p = AVPlayer(url: url)
                p.play()
                player = p
            }
            .onDisappear {
                player?.pause()
                player = nil
            }
    }
}
