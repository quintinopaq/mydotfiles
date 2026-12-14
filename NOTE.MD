# Notas de Troubleshooting — Desktop (Hyprland + NVIDIA + Caelestia)

Registro dos problemas diagnosticados e corrigidos no ambiente **Arch Linux** (`Hyprland 0.57.2` via `uwsm`, `aquamarine 0.16.0`, `nvidia-open 620.70.06`, monitor DisplayPort `DP-1`).

---

## 1. Tela preta ao voltar da suspensão (`systemctl suspend`)

### 1.1. Falha no commit DRM atômico (`ATOMIC_ALLOW_MODESET`)
- **Sintoma:** Ao retornar da suspensão ou troca de VT, o monitor `DP-1` permanecia preto enquanto o compositor e a tela de bloqueio (`caelestia` / `qs`) continuavam rodando.
- **Erro no log** (`/run/user/1000/hypr/*/hyprland.log`):
  ```text
  ERR from aquamarine ]: atomic drm request: failed to commit: Invalid argument, flags: ATOMIC_ALLOW_MODESET
  ERR from aquamarine ]: drm: crtc 210 failed restore
  DEBUG from aquamarine ]: drm: DP-1 is disabled, releasing crtc 210
  ```
- **Solução aplicada:**
  - Adicionado `hl.env("AQ_NO_ATOMIC", "1")` em `desktop/hypr/hyprland.lua`.
  - Adicionado `export AQ_NO_ATOMIC=1` em `desktop/uwsm/env` (vinculado em `~/.config/uwsm/env` via `install_desktop.sh`), garantindo que a variável exista antes da inicialização do backend DRM do `aquamarine`.
- **Como verificar:**
  ```bash
  grep -i "AQ_NO_ATOMIC" /run/user/1000/hypr/*/hyprland.log
  # Esperado: WARN from aquamarine ]: drm: AQ_NO_ATOMIC enabled, using the legacy drm iface
  ```

### 1.2. Serviços legados congelando o Hyprland (`SIGSTOP`/`SIGCONT`)
- **Causa:** As units `/etc/systemd/system/hyprland-suspend.service` e `hyprland-resume.service` executavam `/usr/local/bin/suspend-hyprland.sh` (`killall -STOP Hyprland` / `killall -CONT Hyprland`). Com `NVreg_PreserveVideoMemoryAllocations=1` e `nvidia-suspend`/`nvidia-resume` já ativos, congelar o compositor impedia o tratamento limpo de eventos de *seat*, `logind` e DPMS.
- **Solução aplicada:**
  ```bash
  sudo systemctl disable hyprland-suspend.service hyprland-resume.service
  ```

### 1.3. Suspensão automática com DPMS já desligado + conflito `hypridle` vs Caelestia
- **Sintoma:** Suspensão manual com o monitor ligado voltava normalmente, mas quando o **Caelestia** suspendia automaticamente após desligar a tela (`dpms off`), o `DP-1` não re-treinava o sinal DisplayPort na volta. Além disso, `hypridle` e `caelestia` (`IdleMonitors.qml`) estavam ativos em paralelo enviando comandos conflitantes de `dpms` e `suspend`.
- **Solução aplicada:**
  1. Removido `hl.exec_cmd("hypridle")` do autostart de `desktop/hypr/hyprland.lua` (deixando apenas o Caelestia gerenciar *idle*, bloqueio e suspensão).
  2. Criado hook em `/usr/lib/systemd/system-sleep/99-hypr-dpms.sh` para aguardar 2 segundos após o retorno do S3 (`post`) e forçar um ciclo `dpms("off") -> 1s -> dpms("on")`, re-treinando o link DisplayPort:
     ```bash
     #!/bin/bash
     if [ "$1" = "post" ]; then
         (
             sleep 2
             UID_USER=$(id -u paqarch)
             export XDG_RUNTIME_DIR="/run/user/$UID_USER"
             SIG=$(ls -1t "$XDG_RUNTIME_DIR/hypr/" 2>/dev/null | head -n1)
             if [ -n "$SIG" ]; then
                 export HYPRLAND_INSTANCE_SIGNATURE="$SIG"
                 su -s /bin/bash paqarch -c "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR HYPRLAND_INSTANCE_SIGNATURE=$SIG hyprctl dispatch 'hl.dsp.dpms(\"off\")'; sleep 1; XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR HYPRLAND_INSTANCE_SIGNATURE=$SIG hyprctl dispatch 'hl.dsp.dpms(\"on\")'"
             fi
         ) &
     fi
     ```

---

## 2. PC acordando sozinho logo após `systemctl suspend`

- **Sintoma:** Ao suspender, o sistema entrava em S3 (`deep`) e acordava poucos segundos depois sem intervenção.
- **Causa identificada no `sysfs`:** O mouse `1-8` (`USB Gaming Mouse`, ID `04d9:fc61`) estava com `power/wakeup` habilitado e registrava incremento em `/sys/bus/usb/devices/1-8/power/wakeup_active_count` a cada queda de energia da suspensão.
- **Solução aplicada (regra `udev` permanente):**
  ```bash
  # /etc/udev/rules.d/90-disable-mouse-wakeup.rules
  ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="04d9", ATTR{idProduct}=="fc61", ATTR{power/wakeup}="disabled"
  ```
  *(O teclado `1-3` e o botão Power continuam habilitados para acordar o PC.)*

---

## 3. Cursor travado / baixo refresh rate e sumindo ao parar o mouse

- **Sintoma:** Sensação de cursor em baixo FPS / engasgando e desaparecendo quase instantaneamente ao parar de mexer o mouse (mesmo com `cursor:inactive_timeout = 0`).
- **Causa:** Com `nvidia-open` e DRM legado (`AQ_NO_ATOMIC=1`), o cursor por hardware reimportava buffers KMS continuamente usando *CPU buffer* (`cursor:use_cpu_buffer = 2` / `auto`).
- **Solução aplicada:**
  Adicionado em `desktop/hypr/hyprland.lua` dentro de `hl.config({ ... })`:
  ```lua
  cursor = {
      use_cpu_buffer = 0,
  },
  ```
  *(Alternativa equivalente caso volte a ocorrer: usar cursor por software com `no_hardware_cursors = 1`.)*

---

## 4. NumLock "ligado", mas teclado numérico inativo após suspensão

- **Sintoma:** Ao retornar da suspensão na tela de bloqueio do Caelestia, o LED do NumLock no teclado (`Logitech G413`) está aceso e o sistema reporta `numLock: yes`, mas as teclas do teclado numérico não digitam números até desligar e ligar o NumLock manualmente.
- **Causa:** Na suspensão/retorno com NVIDIA ocorre um *VT switch*, fazendo o `libseat` desabilitar e reabilitar a *seat* (`Disabling seat` → `Enabling seat`). O `libinput` remove e recria o teclado do zero no Hyprland; com `numlock_by_default = true`, o Hyprland já inicializa o dispositivo com `numLock: yes` e acende o LED, mas **não reenvia o evento `wl_keyboard.modifiers`** para o cliente Wayland que já estava focado (a tela de bloqueio `ext-session-lock-v1`). Alternar `input.numlock_by_default` via `hyprctl eval` também não força a ressincronização em teclados já conectados.
- **Solução aplicada:**
  - Hooks em `/usr/lib/systemd/system-sleep/` usando subshell em *background* (`( sleep ... ) &`) são encerrados pelo cgroup assim que `systemd-suspend.service` (`Type=oneshot`) finaliza, antes mesmo do `nvidia-resume.service` concluir o *VT switch*.
  - Por isso, foi criado um serviço `systemd` dedicado que roda **após** `suspend.target` e `nvidia-resume.service`:
    - Script: `/usr/local/bin/hypr-resume-numlock.sh` (aguarda 2s e usa `python3` + `evdev.UInput` para simular `KEY_NUMLOCK` via `/dev/uinput`, funcionando mesmo com a tela bloqueada: se o LED já está aceso, faz `off -> on`; se apagado, faz `on`, com checagem final).
    - Unit: `/etc/systemd/system/hypr-resume-numlock.service` (`WantedBy=suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target`, `After=... nvidia-resume.service`).
  - **Requisito:** pacote `python-evdev` instalado e `/dev/uinput` disponível.
  - **Como verificar após um suspend:** `journalctl -b -u hypr-resume-numlock.service`

---

## 5. Observações sobre Hyprland em Lua (`0.57.2`)

- **`hyprctl keyword` não funciona no modo Lua:** retorna `unknown request`. Para testar opções dinâmicas em tempo de execução, use `hyprctl eval`:
  ```bash
  hyprctl eval 'hl.config({ cursor = { use_cpu_buffer = 0 } })'
  ```
- **API `hl.dsp.dpms`:** exige uma tabela (`{ action = "on" | "off" | "enable" | "disable" }`). Foi adicionado um *wrapper* em `desktop/hypr/hyprland.lua` para aceitar chamadas com string (`hl.dsp.dpms("on")`) vindas de atalhos ou scripts externos sem cair em modo *toggle*.
- **DPMS por input:** `mouse_move_enables_dpms = true` e `key_press_enables_dpms = true` mantidos ativos em `misc`.

