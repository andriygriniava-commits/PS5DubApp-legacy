# PS5 Real-Time Dubbing App (iOS)

## Архітектура MVP (Audio-First)
1. **Remote Play Stream Client:** Підключення до PS5 та отримання відеопотоку.
2. **RoI Cropping (Область інтересу):** Виділення нижньої рамки екрана для розпізнавання лише субтитрів ( економія 80-90% ресурсів).
3. **OCR Module:** Локальне розпізнавання тексту (Apple Vision Framework).
4. **AI Translation (BYOK):** Переклад через Gemini API за допомогою власного ключа користувача.
5. **Real-Time TTS & Audio Routing:** Синтез української мови та виведення в навушники (AirPods).

<!-- build trigger -->
