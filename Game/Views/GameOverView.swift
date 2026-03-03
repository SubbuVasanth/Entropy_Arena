import SwiftUI

struct GameOverView: View {

    let score: Int
    let restartAction: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("Game Over")
                .font(.title)
                .foregroundColor(.white)

            Text("Score: \(score)")
                .foregroundColor(.white)

            Button(action: restartAction) {
                Text("Restart")
                    .font(.headline)
                    .foregroundColor(.black)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 12)
                    .background(Color.yellow)
                    .cornerRadius(14)
            }
        }
        .padding()
        .background(Color.black.opacity(0.8))
        .cornerRadius(20)
    }
}
