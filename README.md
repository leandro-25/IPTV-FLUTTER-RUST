<div align="center">

# 📺 IPTV-FLUTTER-RUST

**App IPTV Brasil — Flutter (Web + Android TV) com backend Bun e servidor SPA Python**

![Flutter](https://img.shields.io/badge/Flutter-3.5+-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Bun](https://img.shields.io/badge/Bun-runtime-000000?logo=bun&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.x-3776AB?logo=python&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Web%20%7C%20Android%20TV-success)
![License](https://img.shields.io/badge/License-MIT-lightgrey)

</div>

---

## 📋 Sobre o projeto

Aplicativo IPTV para o Brasil com canais ao vivo, filmes, séries e guia de programação (EPG). Frontend em Flutter (Web + Android TV), backend em Bun (proxy IPTV + resolução de fontes) e servidor SPA em Python.

## ✨ Funcionalidades

- 📺 Canais ao vivo com player HLS (Web + Android TV)
- 🎬 Catálogo de filmes e séries
- 📖 Guia de programação (EPG)
- 🔍 Busca global
- ⭐ Favoritos e downloads
- 🖼️ Proxy de imagens e conteúdo
- 📱 Interface adaptada para TV (navegação por controle remoto)

## 🛠️ Tecnologias

| Camada | Stack |
|--------|-------|
| Frontend | Flutter, Dart, Riverpod, GoRouter, media_kit, video_player |
| Backend | Bun / Node.js (proxy IPTV) |
| Web | Python SPA server (porta 8093) |
| Plataformas | Web, Android TV |

## 📁 Estrutura de pastas

```
IPTV-FLUTTER-RUST/
├── backend/          # Servidor Bun (proxy IPTV, porta 8787)
├── frontend/         # App Flutter (Web + Android)
│   ├── lib/
│   ├── android/
│   └── web/
├── spa_server.py     # Servidor SPA para build web
├── start.bat         # Inicialização no Windows
└── RELATORIO_AUDITORIA.md
```

## 🚀 Instalação e execução

### Pré-requisitos

- Flutter SDK ^3.5.0
- Bun (https://bun.sh)
- Python 3

### Backend

```bash
cd backend
bun install
bun index.js
```

O backend sobe na porta `8787`.

### Frontend (Web)

```bash
cd frontend
flutter pub get
flutter build web
cd ..
python spa_server.py
```

Acesse `http://127.0.0.1:8093`.

### Frontend (Android TV)

```bash
cd frontend
flutter pub get
flutter build apk
```

### Windows (atalho)

Execute `start.bat`, que inicia backend, servidor web e abre o navegador.

## 🗺️ Roadmap

- [x] Player HLS Web + Android
- [x] Catálogo de filmes e séries
- [x] EPG
- [ ] Tema escuro/claro
- [ ] Suporte a múltiplas playlists
- [ ] Notificações de programas

## 📸 Preview

![Preview](frontend/preview_movies.png)

## 📄 Licença

Uso pessoal/educacional.

## 👤 Autor

**leandro-25** — [github.com/leandro-25](https://github.com/leandro-25)
