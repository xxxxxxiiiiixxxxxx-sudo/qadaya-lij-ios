import SwiftUI

struct ContentView: View {
    @State private var isLoading = true
    @State private var didError = false
    @State private var reloadToken = UUID()

    private let url = URL(string: "https://lij.qadaya-lugawiyat.dz/index.html")!
    // اللون المعتمد لترويسة المجلة (أزرق غامق) خلف شريط الحالة.
    private let brand = Color(red: 26 / 255, green: 35 / 255, blue: 126 / 255)

    var body: some View {
        ZStack {
            brand.ignoresSafeArea()

            WebView(url: url, isLoading: $isLoading, didError: $didError)
                .id(reloadToken)
                .opacity(didError ? 0 : 1)

            if isLoading && !didError {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white)
                    .scaleEffect(1.3)
            }

            if didError {
                errorView
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .statusBarHidden(false)
    }

    private var errorView: some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("تعذّر تحميل المحتوى")
                .font(.headline)
            Text("تحقّق من اتصالك بالإنترنت ثم أعد المحاولة.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("إعادة المحاولة") {
                didError = false
                isLoading = true
                reloadToken = UUID()
            }
            .buttonStyle(.borderedProminent)
            .tint(brand)
            .padding(.top, 4)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground).ignoresSafeArea())
    }
}

#Preview {
    ContentView()
}
