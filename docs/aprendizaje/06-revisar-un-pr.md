# 06 · Cómo leer un Service y revisar un PR

**Objetivo:** poder revisar el código de otra persona (o de Claude) aunque no lo hayas escrito, y dejar una revisión útil en GitHub.

**Antes de empezar:** un *Service* es un archivo `.luau` que es "dueño" de una parte del juego (rondas, infección, mapa). Un *PR* (pull request) es la propuesta de cambio que otra persona revisa antes de entrar a `main`. Un PR es como pedirle a un compañero que mire tu tarea antes de entregarla.

## 1. Leer un Service en 5 pasos

Ejemplo: `src/server/Services/RoundService.luau` (el "árbitro" de las rondas).

1. **Mira el comentario de arriba (líneas 1–4).** Dice quién es el dueño de qué: aquí, el ciclo de fases.
2. **Busca `Init()` y `Start()` (líneas ~223 y ~232).** `Init` deja todo en estado inicial; `Start` arranca el trabajo (aquí, el bucle de rondas).
3. **¿De dónde vienen los datos?** Mira los `require` de arriba (líneas 9–16): `Config` (números), `RoundRules` (reglas puras) y otros Services.
4. **¿Quién cambia qué?** Busca el único lugar que escribe cada cosa. La fase solo cambia en `setPhase` (línea ~30). Si dos sitios cambian lo mismo, es una señal de alerta.
5. **¿Qué limpia?** Busca `Trove` y `cleanupRound` (líneas ~21, ~68, ~214). Pregunta: "¿y si el jugador se va o hay un error?". Aquí `OnPlayerRemoving` destruye el Trove y `pcall` protege el ciclo (línea ~235).

Truco: `RoundRules.luau` no toca el juego, solo calcula (¿quién gana?). Es la parte más fácil de leer.

## 2. Revisar un PR en GitHub

1. Abre el PR y lee la descripción: ¿qué dice que hace?
2. Pestaña **Files changed**: recorre los archivos. Verde = agregado, rojo = quitado.
3. Para comentar una línea, pasa el ratón sobre ella y pulsa el **+ azul**; escribe tu duda y **Start a review**.
4. Arriba a la derecha, **Review changes**: elige **Comment**, **Approve** (todo bien) o **Request changes** (hay que arreglar algo) y **Submit review**.

**Lista de `CONTRIBUTING.md` (sección 5):**
- [ ] Hace lo que dice el Issue, sin cosas extra.
- [ ] Lo probó en Studio (y con varios jugadores en servidor local si aplica).
- [ ] La lógica importante está en el **servidor** y valida lo que manda el cliente.
- [ ] El `CHANGELOG.md` está actualizado.

## 3. Usar a Claude como ayudante

- `/orquestador revisar #PR` (por ejemplo `#61`): Claude lee el PR, lo revisa y te deja una guía corta.
- `/code-review`: revisión rápida de los cambios actuales.

Claude ayuda, pero **la decisión de aprobar es tuya**.

## 4. Caso "trabajo solo por ahora"

GitHub no deja aprobar tu propio PR. Mientras haya una sola persona, esa persona revisa con la guía y la revisión de Claude. La regla de "1 aprobación de otra persona" no se puede saltar a escondidas: es una decisión del **equipo** y debe anotarse en `docs/DECISIONES.md`. Esta lección solo la explica; no la decide.

## Ejercicio (seguro, solo lectura)

1. Abre el PR #61 (mapa gris, pequeño) en GitHub.
2. Recorre **Files changed** con la lista de arriba.
3. Escribe **1 comentario** en una línea (una duda o algo que te gustó) y envía la revisión como **Comment** (no hace falta aprobar).

**Cómo saber que funcionó:** tu comentario aparece en la conversación del PR y pudiste marcar cada punto de la lista como sí, no o no sé.

## Repaso

1. ¿Qué dos funciones buscas primero en un Service y para qué sirve cada una?
2. ¿Por qué es mala señal que dos archivos cambien la misma cosa?
3. ¿Quién decide si se puede fusionar sin segunda aprobación, y dónde se anota?
