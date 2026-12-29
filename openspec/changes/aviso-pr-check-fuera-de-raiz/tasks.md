# Tasks

## 1. Tests que fijan lo que no cambia

- [x] 1.1 Correr `tests/pr-check-mejoras-de-proyectos.Tests.ps1` (C01) y `tests/aviso-proyecto-atrasado.Tests.ps1` (C02) sin modificarlos y pegar la salida en verde, antes de tocar `scripts/sincronizar-proyecto.ps1`
- [x] 1.2 Crear `tests/aviso-pr-check-fuera-de-raiz.Tests.ps1` con S06, S07 y S08 y correrlo en verde antes de tocar `scripts/sincronizar-proyecto.ps1`: `pwsh -NoProfile -File tests/aviso-pr-check-fuera-de-raiz.Tests.ps1`

## 2. Tests primero

- [x] 2.1 Agregar S01, S02, S03, S04 y S05 en `tests/aviso-pr-check-fuera-de-raiz.Tests.ps1` y pegar la salida en rojo
- [x] 2.2 Agregar S09 en `tests/aviso-pr-check-fuera-de-raiz.Tests.ps1` y pegar la salida en rojo

## 3. Implementación

- [x] 3.1 En `scripts/sincronizar-proyecto.ps1`, detectar la subcarpeta (D1) y sacar `pr-check` de `$destinos` antes del paso 3, sin cambiar la salida temprana de `-Aviso` (D2)
- [x] 3.2 En `scripts/sincronizar-proyecto.ps1`, mostrar el aviso con el texto de D3 y aplicar los códigos de salida de D4. S01 a S08 en verde
- [x] 3.3 En `README.md` (párrafo del modo `-Aviso`) y `docs/modo-de-uso.md` (párrafo del modo `-Aviso`), agregar que `pr-check.yml` va en la raíz del repo git porque GitHub no lo ejecuta desde una subcarpeta, y que el script avisa sin moverlo. S09 en verde

## 4. Cierre

- [x] 4.1 Correr la suite completa una vez, `pwsh -NoProfile -File tests/ejecutar.ps1`, y pegar el resumen sin fallas
- [ ] 4.2 (lo corre el usuario) M01, verificar que el cambio aplica en un proyecto de prueba: con la rama activa en este repo, correr `scripts/sincronizar-proyecto.ps1 -Proyecto <subcarpeta del proyecto> -Aviso` sobre un proyecto real con `pr-check.yml` en una subcarpeta y ver la línea con la ruta correcta y el código 1. Queda `[ ]` hasta que el usuario lo confirme en el verify
