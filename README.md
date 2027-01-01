# effective-vim

Vim のポップアップで花火や緑の文字の雨を描きます。macOS 標準の Vim 9.1 と Ubuntu 24.04 コンテナの Vim 9.1 でテストしています。外部プラグインは不要です。

## vim-plug でインストール

[vim-plug](https://github.com/junegunn/vim-plug) の `plug#begin()` と `plug#end()` の間に次の行を追加します。

```vim
Plug 'msfukui/effective-vim'
```

vimrc を読み直して `:PlugInstall` を実行し、Vim を再起動して `:EffectiveVimDemo` を試してください。更新には `:PlugUpdate effective-vim` を使えます。

## Windows Terminal + WSL2 での準備

Windows Terminal で Ubuntu を開き、Linux 側に Vim をインストールします。

```sh
sudo apt update
sudo apt install vim
```

WSL 側の Vim に上記の手順でインストールしてください。Windows Terminal と WSL2 の実機での表示は未確認です。

## macOS / Linux 共通の試し方

Vim 9.1 を推奨します。次の確認コマンドで 1 1 1 1 が表示されれば必要な機能が揃っています。vim-tiny などの簡易版では動かない場合があります。

```vim
:echo has('popupwin') has('timers') exists('*screenpos') exists('*reltimefloat')
```

このディレクトリで次のコマンドを実行します。

```sh
vim -Nu NONE -N --cmd 'set runtimepath^=.' -c 'runtime plugin/effective_vim.vim'
```

### Matrix モード

Vim では Matrix モードが既定です。次のコマンドで、文字の雨を3回に分けて降らせるデモを再生できます。

```vim
:EffectiveVimDemo
```

入力するとカーソル付近から半角カナや数字が流れ、移動すると緑の文字が軌跡に残ります。ヤンクすると範囲を走査し、`dd` では削除行を左から右に光が走り、上下のうち広い側へ短い文字列が散ります。`x` では文字が上昇します。保存するとランダムな列から速度の異なる雨が降ります。スコア表示は出ません。

`:EffectiveVimTheme fireworks` で花火に切り替え、`:EffectiveVimTheme matrix` で Matrix に戻せます。起動時から花火を使うには vimrc に `let g:effective_vim_theme = 'fireworks'` を追加します。

### 花火のデモ

`:EffectiveVimDemo` で約6〜9秒間の花火ショーが始まります。画面下の噴水と6色の光の渦から、左から右への連続打ち上げ、左右同時の大輪へと続き、最後は中央から虹色の輪が5回広がります。端末の描画速度によって長さは変わります。

もう一度実行すると最初から再生します。`:EffectiveVimOff` で途中停止し、通常の演出もオフにできます。再開は `:EffectiveVimOn` です。

### 花火モードの編集時の演出

保存で、金色の尾を引く光が左・右・中央の順に打ち上がります。白い閃光のあとに外輪と内輪が開き、最後に中央でもう一度大輪が開きます。火の粉は広がりながら減速し、金色に変わって落ちていきます。

縦横比が 2:1 の文字セルを想定し、粒が輪を描くように広がります。閃光には * を使い、粒は ● → ○ → · と変化します。記号が半角幅に収まらない環境では O → o → . に切り替わります。

- ノーマルモードと挿入モードで移動すると、カーソルの後ろに白から水色に変わる小さな粒が残ります。長い移動では軌跡が少し揺れ、古い粒から薄れて消えます。`0` と `$` で長い行を往復すると確認できます。
- 入力時は白い光の周りに3色の火花が散り、色を変えながら落ちます。打つたびに配色が切り替わり、連続入力では6色が同時に広がります。画面端では跳ね返ります。0.35秒以内の間隔で変更通知が4回続くと粒が増え、4回ごとに輪が出ます。
- 挿入モードで文字キーを押し続けると、5文字から右上にカウントと残り時間のバーが出ます。25、50、100文字で NICE!、GREAT!!、AWESOME!! が表示され、画面下の6か所からピンク、水色、金色の火花が上がります。
- 5文字以上続いた後で入力が約1.35秒途切れると、中央に ALL CLEAR と合計（例 159 HITS）が出ます。中央のメッセージは約0.75秒明るく表示し、その後約1.75秒かけて段階的に色を薄くします。新しいコンボが始まると前の結果は消えます。端末の対応色数によってフェードの滑らかさは変わります。Vim の InsertCharPre を数えるため、貼り付けや補完では挿入された文字数と一致しない場合があります。カウントと連動演出を止める設定は `let g:effective_vim_score = 0` です。
- ヤンク（`yy`、`yw` など）ではコピー範囲を白から水色の光が左から右へ走ります。画面に収まらない折り返し行など、範囲を取得できない場合はカーソル付近で短く光ります。
- 削除・変更（`dd`、`x`、`cw` など）ではピンク色の粒が赤くなりながら一点に集まり、小さく弾けます。挿入モード中の Backspace は通常の入力と同じ演出です。
- 同時に表示する粒子は最大192個です。画面端では輪の中心を内側に移し、狭い画面では輪を縮小します。最下部のステータス行とコマンド欄は描画範囲から外します。
- 移動時の演出だけを止めるには `:let g:effective_vim_trail = 0` を実行します。1 で再開します。
- `:EffectiveVimOff` で停止し、表示中の演出を消します。
- `:EffectiveVimOn` で再開します。

## 手動インストール

このディレクトリを維持したまま、次の行を vimrc に追加します。

```vim
set runtimepath^=~/projects/effective-vim
```

起動時に無効にする場合は `let g:effective_vim_enabled = 0` も追加してください。

## テスト

```sh
vim -Nu NONE -i NONE -n -es -S test/effects.vim
vim -Nu NONE -i NONE -n -es -S test/score.vim
vim -Nu NONE -i NONE -n -es -S test/matrix.vim
vim -Nu NONE -i NONE -n -S test/edges.vim
python3 test/terminal.py
```

## License

[MIT](LICENSE) © 2027 msfukui
