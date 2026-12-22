# Jeu incrémental (nom à choisir)

Jeu Roblox incrémental / de collection, synchronisé avec [Rojo](https://rojo.space/docs). Thème et nom pas encore choisis.

## Démarrer

Prérequis : [Rokit](https://github.com/rojo-rbx/rokit), Git LFS.

```bash
git lfs install
rokit install
rojo build -o "Game.rbxlx"   # génère la place, à ouvrir dans Roblox Studio
rojo serve                   # port 35100, puis Connect dans le plugin Rojo
```

## Vérifier

```bash
bash tools/check.sh          # lint, format, typecheck, tests
```

Le workflow de développement (worktrees, Studio partagé, issues) est décrit dans [CLAUDE.md](CLAUDE.md).
