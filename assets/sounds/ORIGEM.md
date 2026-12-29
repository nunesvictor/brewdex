# Sons do app

- `colher.mp3`: duas batidas de colher na borda da caneca, o aviso de troca de etapa do guia (#189). Cortado do final do efeito sonoro "Spoon Stirring cup – Sound Effect SFX", de um banco de efeitos sem royalties, escolhido e enviado pelo usuário. O corte vai de 5,66 s a 6,61 s, com o volume normalizado e o fim suavizado.

## Notificações do app do iPhone (#204)
O iOS só toca, numa notificação, um som que esteja no bundle do app, em CAF, WAV ou AIFF. Os dois arquivos em `ios/Runner/Sounds/` saem deste mp3, em PCM de 16 bits, 44,1 kHz, mono:

    ffmpeg -i assets/sounds/colher.mp3 -ar 44100 -ac 1 -c:a pcm_s16le ios/Runner/Sounds/colher.caf
    ffmpeg -i assets/sounds/colher.mp3 -filter_complex "[0:a]asplit[a][b];[b]adelay=1200[bd];[a][bd]amix=inputs=2:normalize=0" \
      -ar 44100 -ac 1 -c:a pcm_s16le ios/Runner/Sounds/colher-2x.caf

O `colher-2x.caf` é o aviso do fim do período ideal: a colher duas vezes, com 1,2 s entre as duas, como no app.
