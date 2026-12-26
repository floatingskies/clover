# Documentação do Clover GNU/Linux

- [Propósito e filosofia](proposito.md)
- [Recursos](features.md)
- [Versões (26.12.15, esquema AA.MM.x)](versoes.md)
- [Arquitetura e pacotes](arquitetura.md)
- [Build da ISO e testes](build.md)
- [Repositório APT e rebuilds upstream](repositorio-apt.md)
- [CI/CD (GitHub Actions)](ci-cd.md)
- [Perfil da organização clover-devel](../org-profile/profile/README.md)
- Site oficial (repositório separado): https://clover-devel.github.io/site/
- [Solução de problemas](solucao-de-problemas.md)

Comandos rápidos:

```bash
central-clover                 # Central Clover (Python + GTK 3)
clover-look breeze|breeze-dark|clover|raspberry|pop|clover-dark|raspberry-dark|pop-dark
clover-init status|list|set sysvinit|runit
clover-wallpaper-sync          # papel de parede do Plasma no SDDM
clover-migrate --check         # versão atual e estado do repositório
clover-doctor --text
clover-services
clover-rescue
clover-help
clover-install
clover-update
yogurt search app              # Yogurt: APT + Flatpak + Homebrew + AM
yogurt install gh:owner/repo   # release GitHub/GitLab -> .deb -> APT
yogurt-gui                     # Yogurt GUI (GTK 3, Pamac/Shelly style)
```
