//
//  URLWebView.swift
//  MemoryMate
//
//  Created by Jectofer Ramirez on 2/26/26.
//

import SwiftUI
import WebKit

struct URLWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.allowsBackForwardNavigationGestures = true
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.load(URLRequest(url: url))
    }
}
