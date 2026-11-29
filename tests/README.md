# Tests

`check.sh` exécute les vérifications rapides utilisées par la CI des pull
requests :

- syntaxe `bash` de tous les scripts ;
- ShellCheck ;
- actionlint sur les workflows ;
- validation YAML ;
- schéma de `cores/cores.json` et unicité des noms ;
- cohérence de `installer/cores.list` avec le manifeste ;
- aide et fichiers XML de l'installateur ;
- parsing du patch BORE ;
- compilation et exécution du test de la manette ;
- régénération déterministe du schéma de câblage ;
- `image/build.sh` avec un faux arbre Armbian.

Les outils requis : `bash`, `git`, `jq`, `g++`, `python3` avec PyYAML,
`shellcheck` et `actionlint`.

```sh
./tests/check.sh
```
