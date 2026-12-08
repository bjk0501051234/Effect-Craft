# EffectCraft Netlify 배포 패키지

이 ZIP은 EffectCraft 원본 소스에 Netlify 빌드 설정을 추가한 **Git 연동 배포용 패키지**입니다.
브라우저에서 바로 실행되는 완성본 ZIP(드래그 앤 드롭용)은 아닙니다. 원본 앱은 Rust를 WebAssembly로 컴파일해야 하므로 Netlify 빌드 환경에서 컴파일하도록 구성했습니다.

## 배포 방법

1. ZIP을 압축 해제합니다.
2. 압축 해제한 폴더 안의 파일과 폴더 전체를 새 Git 저장소의 루트에 올립니다. `netlify.toml`과 숨김 파일도 함께 포함해야 합니다.
3. Netlify에서 **Add new project → Import an existing project**를 선택하고 해당 Git 저장소를 연결합니다.
4. 빌드 설정은 `netlify.toml`에 이미 있습니다. 별도로 바꾸지 않고 Deploy를 실행하면 됩니다.

Netlify는 `packaging/web/netlify-build.sh`를 실행합니다. 이 스크립트는 Rust stable과 `wasm32-unknown-unknown` 타깃을 준비하고, 이 소스에 고정된 `wasm-bindgen` CLI 버전을 설치한 뒤 프로젝트 자체의 `cargo xtask web` 빌드를 실행합니다.

## 중요 사항

- 이 소스 ZIP을 Netlify의 수동 드래그 앤 드롭 배포에 그대로 넣으면 앱이 실행되지 않습니다. 수동 배포는 이미 빌드된 정적 사이트 파일이 필요합니다.
- 첫 빌드는 Rust와 의존 crate를 내려받아 컴파일하므로 시간이 오래 걸리고, Netlify 빌드 시간/메모리 한도에 따라 실패할 수 있습니다.
- 앱은 서버 백엔드 없이 브라우저에서 동작합니다. 프로젝트와 미디어는 브라우저 저장소에 저장됩니다.
- 배포 후 `https://` 주소로 접속해야 WebGPU 등 보안 컨텍스트가 필요한 브라우저 기능을 사용할 수 있습니다.
- WebGPU가 지원되지 않는 브라우저에서는 앱이 WebGL2 폴백을 시도합니다.

## 빌드 결과

성공하면 Netlify가 `target/web/dist`를 배포합니다. 생성되는 파일에는 `index.html`, `effectcraft_web.js`, `effectcraft_web_bg.wasm`, worker/audio-worklet, 서비스 워커, PWA manifest 및 아이콘이 포함됩니다.
