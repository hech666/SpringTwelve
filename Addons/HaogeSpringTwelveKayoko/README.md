# Kayoko integration in Settings Collection

Kayoko is an iOS clipboard manager. This directory contains source derived from
Kayoko, originally by Alexandra Aurora Göttlicher, under GNU GPL version 3.
The upstream project is https://github.com/hech666/Kayoko. See `COPYING` for
the complete license. Settings Collection integration changes include combining
the original SpringBoard Core and UIKit Helper into the existing
`HaogeSpringTwelve.dylib`, routing initialization by process, and exposing the
settings page through the Settings Collection preference bundle.

The Kayoko daemon remains a separate executable because it monitors pasteboard
change notifications; its launchd job and Sandy profile are retained.
