# Shirube (標) — Organic Launch & Marketing Kit

Canonical links:
- **GitHub Repo:** `https://github.com/Joelsonsmendonca/shirube`
- **Landing Page (GitHub Pages):** `https://joelsonsmendonca.github.io/shirube/`
- **Direct Releases:** `https://github.com/Joelsonsmendonca/shirube/releases/latest`

---

## 1. Core Positioning (Why Shirube stands out)

> **One-liner (EN):** *An open-source, 100% offline Japanese writing & FSRS-5 companion to Anki — built for S Pen / Apple Pencil with real KanjiVG stroke data and serverless Bluetooth/USB/Wi-Fi sync.*
>
> **One-liner (PT-BR):** *Um app open-source e 100% offline para aprender japonês escrevendo com a S Pen (KanjiVG + FSRS-5), com integração nativa ao Anki e sync direto por Bluetooth/USB/Wi-Fi sem nuvem.*

**Pain points we solve that Duolingo / paid apps miss:**
1. No gamified hearts, streaks-for-money, or forced cloud accounts.
2. Real stylus handwriting practice with automatic palm rejection (S Pen & Apple Pencil) + non-punitive KanjiVG overlay comparison.
3. Works in airplane mode (embedded offline audio for 128 Kana/Dakuten/Yoon/mini-words + SQLite + local FSRS-5).
4. Syncs PC ↔ Android directly via **Bluetooth RFCOMM (no tethering)**, **USB cable**, or **LAN Wi-Fi** — zero server cost.
5. Plays nicely with **AnkiDroid** and **AnkiConnect** instead of trapping your data.

---

## 2. Launch Sequence (Zero-Budget Organic Waves)

### Wave 1 — Distribution & Trust (Day 0)
1. Tag `v0.1.0` on GitHub so GitHub Actions builds signed Android ARM64 APK + Linux `.deb`/`.tar.gz` + Windows `.exe` + macOS `.dmg` + `latest.json` (SHA-256).
2. Enable **GitHub Pages** (Source: *GitHub Actions*) so `https://joelsonsmendonca.github.io/shirube/` goes live.
3. Submit to **IzzyOnDroid** (fast path for Android open-source APKs from GitHub Releases) and open an RFP on **F-Droid**.
4. List on **AlternativeTo** as a free, open-source alternative to *Skritter*, *Duolingo*, *Kana Town*, and *Write It! Japanese*.

### Wave 2 — High-Intent Communities (Days 1–5)

#### A. Reddit — `r/S25Ultra` & `r/GalaxyTab` (S Pen hook — highest organic engagement!)
**Title:** `I built a free, 100% offline Japanese writing app designed specifically for the S Pen (KanjiVG + FSRS-5 + AnkiDroid)`

**Body:**
> I wanted a calm, dark-OLED app to practice writing Japanese with the S Pen on my Galaxy S25 Ultra without ads, subscriptions, or accidental palm touches scrolling the canvas.
>
> So I built **Shirube (標)** — completely free, open-source (GPL-3.0), and ~24 MB:
> - **Auto S Pen palm rejection:** the moment the stylus touches the canvas, finger input is locked out (with a 1-tap toggle).
> - **Real KanjiVG stroke order:** 3-step loop (visual mnemonic + offline Japanese audio → guided tracing → freehand recall with green overlay comparison).
> - **FSRS-5 spaced repetition + Android home-screen widget:** shows due reviews and launches straight into recall mode.
> - **Direct PC ↔ Phone sync without cloud:** sync over Bluetooth RFCOMM (no tethering!), USB cable, or local Wi-Fi with a 6-digit PIN.
> - **AnkiDroid companion:** send learned kana and unlocked words straight to AnkiDroid without duplicates.
>
> Landing page & downloads: https://joelsonsmendonca.github.io/shirube/
> Source code (GPL-3.0): https://github.com/Joelsonsmendonca/shirube
>
> Happy to answer questions or take feedback from other S Pen users!

#### B. Reddit — `r/Anki` (Anki companion hook!)
**Title:** `[Open Source] Shirube: an offline KanjiVG writing & FSRS-5 companion that pushes learned kana/words straight into AnkiDroid & AnkiConnect`

**Body:**
> Most Japanese apps try to replace Anki and lock your progress behind a subscription. I built **Shirube (標)** specifically as a **writing-first companion to Anki** (GPL-3.0, 100% offline):
> - Practice all 92 Hiragana & Katakana (plus Dakuten, Yoon, and confusable pairs like ぬ/め, シ/ツ, ソ/ン) with real KanjiVG stroke guides and FSRS-5.
> - One-tap export straight into **AnkiDroid** (`ContentProvider`) on Android, **AnkiConnect** on Desktop, or clean `.tsv` — tracked locally in SQLite so re-exporting never creates duplicate notes.
> - Peer-to-peer local sync between Android and Linux/desktop over Bluetooth RFCOMM, USB, or LAN Wi-Fi.
>
> GitHub & releases: https://github.com/Joelsonsmendonca/shirube

#### C. Reddit — `r/LearnJapanese` (Check weekly Self-Promotion rule / modmail first!)
**Title:** `[Resource] Shirube (GPL-3.0): free, offline Hiragana/Katakana writing app with KanjiVG stroke guides, FSRS-5, confusable-pairs drill & Anki export`

#### D. Hacker News — `Show HN` (Technical engineering hook!)
**Title:** `Show HN: Shirube – Offline Japanese writing app (Flutter, KanjiVG, FSRS-5, BlueZ RFCOMM sync)`

**Founder comment:**
> Hi HN! I built Shirube (GPL-3.0) because I wanted a lightweight, offline-first Japanese writing trainer for my Linux desktop and Android S Pen without cloud accounts or subscriptions.
>
> A few technical details that might interest HN:
> - **Pure Dart domain core (`src/core`):** zero Flutter/UI dependencies; houses the FSRS-5 scheduler, KanjiVG 0..109 SVG stroke parser/validator, local civil-date streak math (DST-safe), and deterministic append-only UUIDv4 review-log sync reducer.
> - **Serverless Bluetooth RFCOMM sync without tethering or root:** on Linux, Shirube registers a custom SPP UUID via BlueZ D-Bus `org.bluez.ProfileManager1` (unprivileged!) and bridges RFCOMM frames to the same ephemeral PIN-guarded handler used by LAN Wi-Fi and USB (`adb reverse`).
> - **Footprint discipline:** Noto JP variable fonts are subsetted from 22 MB down to 1.3 MB, producing a ~24 MB ARM64 APK with 128 offline Japanese MP3s and all 92 KanjiVG SVGs embedded.
>
> Repo: https://github.com/Joelsonsmendonca/shirube
> Site: https://joelsonsmendonca.github.io/shirube/

#### E. Reddit — `r/opensource`, `r/linux`, `r/FlutterDev`
Focus on: native Linux GTK + Android single codebase, BlueZ `ProfileManager1` unprivileged RFCOMM sync, font subsetting (`22 MB → 1.3 MB`), and strict GPL-3.0 offline architecture.

---

## 3. Short-Form Video Script (Reels / TikTok / YouTube Shorts — 28 seconds)

### PT-BR Script (9:16 Vertical — Record directly on Galaxy S25 Ultra with S Pen)
- **0–3s (Hook visual + texto na tela):** S Pen encostando na tela OLED preta escrevendo **あ** com traço fluido.
  - *Texto:* **"Cansei de app de japonês cheio de anúncio — criei o meu grátis e 100% offline."**
- **3–10s (Fluxo de 3 passos):** Mostra o Passo 1 (associação visual do `あ` + áudio nativo) → Passo 2 (traço guiado KanjiVG) → Passo 3 (escrita livre + sobreposição verde de acerto).
  - *Texto:* **"Traço real do KanjiVG + rejeição de palma automática para S Pen."**
- **10–17s (Retenção de verdade):** Mostra o treino rápido de pares confusos (`シ` vs `ツ`, `ぬ` vs `め`) + o **Widget na tela inicial do Android** com sequência e revisões FSRS-5.
  - *Texto:* **"Revisão inteligente (FSRS-5), widget na tela inicial e envio direto pro AnkiDroid."**
- **17–23s (Diferencial matador):** Mostra o celular em **Modo Avião** sincronizando direto com o PC pelo **Bluetooth** (sem internet, sem conta).
  - *Texto:* **"Sincroniza celular e PC até por Bluetooth — sem conta, sem nuvem, 24 MB."**
- **23–28s (CTA):** Logo da Kitsune + link na bio (`joelsonsmendonca.github.io/shirube`).
  - *Texto:* **"Shirube — 100% grátis e open-source. Link na bio."**

### EN Script (Same 28s visual cut — dub/subtitles for global Shorts & Reddit video)
- **0–3s:** *"I got tired of bloated subscription Japanese apps — so I built a free, 100% offline one for the S Pen."*
- **3–10s:** *"Real KanjiVG stroke order, automatic palm rejection, and calm freehand recall."*
- **10–17s:** *"FSRS-5 spaced repetition, confusable-pairs drills, home-screen widget, and 1-tap AnkiDroid export."*
- **17–23s:** *"Even syncs Android ↔ Linux over direct Bluetooth in airplane mode. Zero cloud accounts."*
- **23–28s:** *"Shirube — free & GPL-3.0 open-source. Link in bio / comments."*
