# server-mock

Тестовый "сервер" для демо загружаемого сплеша. Приложение читает `splash/config.json`.

```json
{ "type": "image", "url": "https://raw.githubusercontent.com/gjfhfh/Splash/main/server-mock/splash/newyear.png", "icon": "Blue" }
```

- `type`: `image` или `video`.
- `url`: ссылка на ассет (только HTTPS). `null` или нет поля: кастомный сплеш выключен.

- `icon`: `Blue`, `Green`, `Red`. `null` или нет поля: стандартная иконка. Другое значение ничего не меняет.

Ассеты: `splash/newyear.png`, `splash/spring.png`, `splash/intro.mp4` (для него `type: "video"`).

Чтобы сменить сплеш, поменяйте `url` (и `type`). Новый файл кладите под новым именем.
`raw.githubusercontent.com` кэширует ответы примерно на 5 минут, поэтому изменения видны не сразу.
