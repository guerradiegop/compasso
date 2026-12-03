# Compasso

Cronômetro de seminários para Android. Cada evento reúne grupos nomeados, uma sequência de etapas com durações próprias e um sentido de contagem. A interface está em português do Brasil.

## Durante o seminário

1. Toque em **Criar primeiro evento**. Escolha a data no calendário (o dia atual vem selecionado). Informe os nomes dos grupos e os títulos e durações das etapas. Escolha contagem normal ou regressiva.
2. Selecione o grupo e toque em **Iniciar apresentação**. Enquanto a contagem estiver ativa em primeiro plano, a tela permanece ligada.
3. Ao atingir a duração de uma etapa, o relógio inicia a próxima. O botão **Encerrar etapa** antecipa essa transição. **Pausar** suspende a contagem até você tocar em **Continuar**.
4. Quando a última etapa atinge seu limite, o título **Tempo ultrapassado** e o relógio aparecem em vermelho. A contagem do excedente é sempre crescente, inclusive em eventos regressivos. Toque em **Concluir apresentação** para salvar e selecionar o próximo grupo. Também é possível concluir manualmente durante a última etapa.
5. Em **Histórico**, combine os filtros de dia e evento. O filtro de dia usa a data escolhida na criação do evento. Registros de versões anteriores conservam o dia original. Abra uma apresentação para consultar os tempos de cada etapa e o excedente. O total inclui o excedente.
6. Para excluir apenas uma apresentação, abra o registro e toque em **Excluir apresentação**. Para excluir um evento inteiro, selecione-o no filtro e toque em **Excluir evento**. A confirmação indica quantas apresentações serão removidas, inclusive as de outros dias. Uma apresentação em andamento precisa ser concluída antes de excluir seu evento.

Os dados e o tema ficam no armazenamento privado do aplicativo. O tempo em pausa é excluído. Ao reabrir uma apresentação em andamento, o aplicativo calcula o tempo decorrido a partir do instante salvo, inclusive se mais de uma etapa tiver terminado.

## Tela cheia

Na aba **Cronômetro**, toque no ícone de tela cheia na barra superior. A tela exibe o título da etapa, o relógio, as etapas encerradas e o tempo acumulado. Gire o celular para alternar entre retrato e paisagem. Toque em qualquer ponto da tela ou use **Voltar** para retornar aos controles. A contagem continua ao entrar, girar e sair.

## Instalação do APK 1.2

O APK entregue aparece no Android como **Compasso Apresentações** e pode ser instalado ao lado das versões 1.0 e 1.1. O histórico da instalação anterior continua acessível no aplicativo original. Cada instalação possui seu próprio armazenamento.

## Executar e compilar

Projeto preparado com Flutter 3.29.3, Dart 3.7.2, JDK 17 e Android SDK 35. A versão mínima é Android 5.0 (API 21). No diretório que contém o arquivo pubspec.yaml:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

O comando padrão mantém o identificador original `br.app.compasso`. Para gerar a variante que instala ao lado da versão anterior, defina a variável de ambiente `ORG_GRADLE_PROJECT_presentationEdition=true` antes de compilar. Essa variante usa `br.app.compasso.apresentacoes`.

O APK universal é gerado em `build/app/outputs/flutter-apk/app-release.apk`. A configuração de compilação utiliza a chave local de desenvolvimento. Para publicar uma versão própria ou manter atualizações com a mesma identidade, configure e guarde sua chave de distribuição.

## Contraste

Razões calculadas a partir das luminâncias relativas sRGB. O teste automatizado verifica o mínimo de 4,5:1 para estes pares.

| Elemento | Primeiro plano | Fundo | Contraste |
| --- | --- | --- | ---: |
| Texto no tema claro | #10373C | #F1F9F8 | 12,02:1 |
| Texto no tema escuro | #E2F8F6 | #10292D | 13,79:1 |
| Botão principal claro | #FFFFFF | #006771 | 6,61:1 |
| Botão principal escuro | #10292D | #83E6DF | 10,42:1 |
| Título e tempo da etapa | #FFFFFF | #073C44 | 12,08:1 |
| Estado da contagem | #83E6DF | #073C44 | 8,25:1 |
