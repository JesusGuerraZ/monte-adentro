# Monte Adentro — Documento de diseño (GDD)

Versión 0.8 (beta) · Táctica por turnos en 3D para PC (Windows, macOS, Linux) · Godot 4.8 · Español (Colombia), inglés y portugués de Brasil

> **Alcance de este documento.** Describe el juego completo, de inicio a fin. La beta incluida contiene el **Acto I completo** y todo lo marcado con **[Beta]**.

## 1. Visión

**En una frase:** diriges una unidad ficticia del Ejército colombiano que debe recuperar un territorio en conflicto, donde ganar un combate y ganar la confianza de la gente no siempre son lo mismo.

**Qué toma de XCOM 2:** dos acciones por turno, coberturas, porcentajes de acierto, ocultamiento y emboscada, grupos enemigos que se activan, soldados con nombre que pueden morir y una capa estratégica contra el reloj.

**Qué lo hace distinto:**

1. **Entregarse es una salida.** Todo enemigo puede rendirse. Un capturado da inteligencia y legitimidad; un muerto no da nada.
2. **Legitimidad como recurso.** Los civiles, sus casas y sus cultivos importan. Un territorio que desconfía no avisa de minas ni de emboscadas.
3. **Un lugar concreto.** Cafetales en terraza, selva, páramo, ríos y pueblos reales en su geografía, no escenarios genéricos.

**Pilares para decidir:** cada acción tiene un costo legible; la información es tan valiosa como la puntería; la violencia siempre deja consecuencias.

## 2. Tratamiento del tema

El conflicto colombiano dejó millones de víctimas y sigue siendo reciente. Por eso:

- Las facciones, unidades y personas son **ficticias**. No aparecen grupos, líderes ni operaciones reales.
- El jugador representa al Estado, pero el guion no lo exime: hay mandos que presionan por resultados, y ceder tiene costo.
- **Nunca se premian las bajas.** No hay puntos ni dinero por matar. Dañar civiles resta siempre.
- No se muestran torturas, violencia sexual ni sangre explícita. No hay menores combatientes en pantalla; el reclutamiento se trata en la narrativa.
- Antes del lanzamiento se harán lecturas con víctimas, excombatientes, militares retirados e historiadores. Es un requisito, no un extra.

Clasificación prevista: mayores de 16 o 17 años, según el sistema.

## 3. Mundo e historia

**Lugar:** la provincia ficticia de **Alto Quimbayo**: cordillera cafetera, un valle, un río navegable, selva y páramo. **Época:** de mayo de 2004 a marzo de 2005 en el Acto I. Coincide con los años de la desmovilización paramilitar y con el periodo en que la JEP sitúa la mayoría de los «falsos positivos».

| Facción | Quiénes son | Cómo combaten |
|---|---|---|
| **Compañía Jaguar** (jugador) | Unidad pequeña enviada a una zona que el Estado abandonó | Versátil, pocos hombres, mucha información |
| **Frente Quebracho** | Insurgencia con décadas en el monte y una causa que se desgastó | Emboscadas, minas, supresión |
| **Autodefensas del Hondo** | Paramilitares financiados por terratenientes | Agresivos, bien armados, usan civiles como presión |
| **La Mapaná** | Red de narcotráfico que financia a ambos bandos | Mercenarios, drones, blindados artesanales |
| **La comunidad** | Campesinos, guardia indígena, consejos afro, maestros | No combate; informa, protege o se cierra |

### Personajes

- **Sgto. Valeria Rojas, «Jaguar»**: lidera la escuadra. Creció en un pueblo desplazado. **[Beta]**
- **Slp. Efraín Cuero, «Trueno»**: explosivista del Pacífico. Desactiva minas porque una mató a su hermano. **[Beta]**
- **Cabo Luz Mosquera, «Colibrí»**: enfermera. Atiende a quien caiga, sea del bando que sea. **[Beta]**
- **Cabo Tomás Ipia, «Cóndor»**: tirador nasa. Su comunidad no aprueba que esté en el Ejército. **[Beta]**
- **Coronel Arango**: superior de la compañía. Pide resultados rápidos y no pregunta cómo.
- **«Tizón»**: comandante del Quebracho; puede ser enemigo, prisionero o aliado. **[Beta]**
- **Amparo Lucumí**: lideresa comunitaria. Su confianza abre o cierra media campaña.

### Campaña

**Acto I. La Esperanza [Beta]**

| # | Misión | Objetivo | Enemigo | Concepto que enseña |
|---|---|---|---|---|
| 1 | La Esperanza, finca cafetera, alba | Liberar y evacuar a dos rehenes | Quebracho | Moverse, cubrirse, emboscar |
| 2 | Camino a la escuela, vereda, día | Desactivar 4 minas en 12 turnos | Quebracho | Minas y tiempo |
| 3 | La noche del mercado, pueblo | Resistir 7 turnos y proteger civiles | Autodefensas | Defensa y vigilancia |
| 4 | La cocina, selva con lluvia | Inutilizar un laboratorio y salir | La Mapaná | Sigilo y alarma |
| 5 | El contador, páramo con niebla | Capturar vivo a un hombre | Autodefensas | Rendición |
| 6 | Monte adentro, cañón, ocaso | Escoltar a tres personas que dejan las armas | Autodefensas | Escolta |

Hay tres decisiones: reparar la finca o irse (tras la 1), firmar o no el informe falso de Arango (tras la 3) y qué hacer con los libros del contador (tras la 5). El acto tiene tres finales, **Palabra cumplida**, **Una calma prestada** y **Tierra arrasada**, según la legitimidad y la denuncia. El epílogo nombra lo que pasó con Arango, los dos jóvenes, Tizón y los soldados perdidos.

### Archivo histórico [Beta]

Nueve páginas que se abren al avanzar separan la ficción de los hechos y citan su fuente. También aparecen en la pantalla de carga.

| Hecho | Eco en el juego | Fuente |
|---|---|---|
| La Violencia, Frente Nacional y origen de las guerrillas | El Quebracho y sus décadas en el monte | [CIDOB](https://www.cidob.org/publicaciones/conflicto-en-colombia-antecedentes-historicos-y-actores) |
| 12.673 víctimas de minas entre 1990 y febrero de 2026 | Misión 2 y la historia de Cuero | [Radio Nacional](https://radionacional.co/actualidad/paz/colombia-promedia-352-victimas-al-ano-por-minas-antipersonal-y-municion-sin-explotar) |
| 450.664 homicidios entre 1985 y 2018, y sus responsables | Tres facciones y mandos que no quedan exentos | [Swissinfo](https://www.swissinfo.ch/spa/las-cifras-que-deja-el-informe-de-la-comisi%c3%b3n-de-la-verdad-en-colombia/47711396) |
| «Falsos positivos»: al menos 6.402 víctimas (2002-2008); 7.961 casos registrados (1990-2016) | Decisión tras la misión 3; matar nunca da premios | [La Silla Vacía](https://www.lasillavacia.com/historias/silla-nacional/asi-llego-la-jep-a-la-cifra-de-6402-victimas-de-falsos-positivos), [Cambio](https://cambiocolombia.com/poder/articulo/2026/11/la-jep-elevo-la-cifra-del-horror-registro-7961-casos-de-falsos-positivos) |
| Dejación de armas en 2017 | Misión 6 y epílogo | [Cancillería](https://www.cancilleria.gov.co/sala-de-prensa/noticias/resumen-del-acto-final-de-dejacion-de-armas-de-las-farc-en-mesetas-meta) |

**Acto II. Dos fuegos (misiones 7 a 16).** Entran las Autodefensas. Arango ordena no tocarlas. El jugador elige obedecer, investigar en secreto o enfrentarlo. La Mapaná intensifica el conflicto si nadie corta sus rutas.

**Punto de quiebre.** Si firmaste el informe falso en el Acto I, un soldado de la escuadra te denuncia. No existe una opción cómoda.

**Acto III. Monte adentro (misiones 17 a 22).** Asalto al laboratorio central, captura de Arango o de sus pruebas y negociación con lo que queda del Quebracho.

| Final | Condición |
|---|---|
| **Palabra cumplida** | Legitimidad ≥ 70 y Tizón vivo: el frente se desmoviliza y la última misión es proteger la entrega de armas |
| **Tierra arrasada** | Legitimidad < 30: victoria militar en un territorio vacío |
| **Justicia** | Pruebas completas contra Arango; la compañía testifica y se disuelve |
| **Retirada** | El Control enemigo llega a 100 |

## 4. Ciclo de juego

1. **Mapa provincial:** llegan alertas; eliges una y pierdes las demás.
2. **Preparación:** escuadra de 4 a 6, equipo e información disponible.
3. **Misión táctica:** de 20 a 40 minutos.
4. **Consecuencias:** heridos, ascensos, inteligencia, legitimidad y reacción de la comunidad.
5. **Base:** investigar, construir, entrenar, recuperar.

Campaña estimada: 22 misiones principales y de 10 a 15 secundarias, entre 25 y 35 horas.

## 5. Sistema táctico **[Beta]**

### Turno y acciones

Cada soldado tiene 2 acciones. Moverse dentro del borde azul cuesta 1; hasta el amarillo, 2. Disparar termina el turno del soldado.

### Fórmula de acierto

`Acierto = Puntería − Cobertura ± Distancia + Altura ± Estados`, limitado entre 1 % y 100 %. El juego siempre muestra el desglose y tira el dado con ese número exacto, sin ayudas ocultas.

| Factor | Efecto |
|---|---|
| Media cobertura / completa | −20 / −40 |
| A cubierto (con cobertura) | −30 e inmune a críticos |
| Distancia, armas comunes | +18 de cerca a −20 de lejos |
| Distancia, fusil de precisión | Penaliza solo a menos de 5 casillas |
| Dos niveles de altura o más | +15 |
| Emboscada desde oculto | +15 y +30 de crítico |
| Humo / Supresión | −25 / −40 |
| Fuego de reacción | −15 |
| Flanqueado o sin cobertura | +40 de crítico |

Crítico base: 10 %. Un crítico suma 2 de daño.

### Reglas principales

- **Cobertura:** cuenta solo si queda entre el atacante y el objetivo. El borde de una terraza también cubre.
- **Línea de visión:** se puede asomar desde una esquina. Las ventanas dejan ver y disparar.
- **Ocultamiento:** la escuadra empieza oculta. Un enemigo la descubre a 6 casillas o menos con línea de visión.
- **Activación:** al detectarte, todo el grupo enemigo corre a cubrirse y puede activar tu vigilancia.
- **Destrucción:** las granadas rompen coberturas y muros, y alertan a quienes estén a 8 casillas o menos.
- **Minas:** ocultas. El explosivista las detecta a 4 casillas; los demás, solo al lado.
- **Caídos:** un soldado a 0 de vida se desangra en 3 turnos. La enfermera lo estabiliza.

### Intimar rendición

Alcance de 9 casillas, una vez por enemigo y turno. Probabilidad máxima: 90 %.

| Condición | Suma |
|---|---|
| Base | +20 |
| Vida perdida | hasta +50 |
| Flanqueado | +20 |
| Cada compañero del grupo caído | +12, máximo +30 |
| A quemarropa | +15 |
| Aislado | +15 |
| Bajo supresión | +15 |
| Es comandante | −25 |
| Es el contador | +20 |

## 6. Clases

**[Beta]** Hay tres ascensos, con 2, 5 y 9 puntos de experiencia, y en cada uno se elige una mejora entre varias. Una misión cumplida da 2 puntos y cada captura, 1. Matar no da nada. El juego completo llega a 7 rangos.

| Clase | Papel | Habilidades iniciales **[Beta]** | Ramas en el juego completo |
|---|---|---|---|
| **Asalto** | Flanquear | Carga, granada | *Punta de lanza* (movilidad) / *Líder* (da acciones) |
| **Explosivos** | Controlar | Supresión, desminado, granada | *Artillero* / *Zapador* |
| **Enfermera** | Sostener | Botiquín, humo | *Rescate* / *Humanitaria* (mejora rendiciones) |
| **Tirador** | Rematar | Tiro certero | *Halcón* (distancia) / *Rastreador* (ocultamiento) |
| **Comunicaciones** | Informar | — | *Interferencia* / *Apoyo aéreo* |
| **Guía local** | Explorar | — | Civil voluntario. No dispara; revela rutas y minas |

**Vínculos:** dos soldados que sobreviven juntos ganan una acción cooperativa. **Trauma:** ver morir a un compañero o a un civil baja la voluntad; se trata con descanso, no con dinero.

## 7. Enemigos

| Unidad | Vida | Puntería | Comportamiento |
|---|---|---|---|
| Combatiente **[Beta]** | 4 | 60 | Busca cobertura y flanco |
| Explorador **[Beta]** | 3 | 65 | Rápido, patrulla |
| Ametralladorista **[Beta]** | 6 | 55 | Fuego pesado |
| Comandante **[Beta]** | 8 | 68 | Granada; difícil de rendir |
| Minador | 4 | 55 | Siembra minas durante la misión |
| Sicario **[Beta]** | 4 | 68 | Rápido y preciso |
| Patrullero **[Beta]** | 5 | 62 | Avanza en pareja |
| Francotirador **[Beta]** | 4 | 64 | Dispara de lejos |
| Capataz **[Beta]** | 12 | 68 | Jefe con 3 acciones |
| Contador **[Beta]** | 4 | — | Desarmado; hay que capturarlo vivo |
| Blindado artesanal | 18 | 60 | Jefe; débil por detrás |
| Dron de carga | 3 | — | Suelta explosivos marcados un turno antes |

La IA puntúa cada casilla alcanzable según cobertura frente a cada amenaza, acierto posible, distancia y humo. No hace trampa con los dados.

## 8. Capa estratégica

**[Beta]** Campamento con cuatro pestañas: Misión (mapa y selección de 4 soldados), Escuadra, Taller y Archivo. Cada misión da 30 suministros, más 5 por captura y 5 por civil a salvo. Quien termina con la mitad de la vida o menos descansa una misión. La muerte es permanente y llega un reemplazo si falta una clase. Perder una misión permite repetirla. El guardado es automático.

| Mejora del taller [Beta] | Costo | Efecto |
|---|---|---|
| Chalecos ligeros | 35 | +1 de vida |
| Miras de punto rojo | 40 | +5 de puntería |
| Detectores de metal | 25 | Todos detectan minas a 3 casillas |
| Evacuación médica | 30 | Los caídos resisten 5 turnos y nadie descansa por heridas |

**Personalización [Beta].** Cada soldado se edita con vista 3D, miniaturas reales de cada opción y muestras de color: nombre, apodo, rostro, piel, peinado, color de pelo, barba, casco o sombrero, gafas, pintura facial, uniforme, chaleco y arma. No cambia las reglas. Los reclutas llegan con aspecto al azar.

**Accesorios [Beta].** Cada soldado lleva uno y solo existe uno de cada clase, así que hay que decidir quién lo usa: placas pesadas, proveedor largo, botiquín de bolsillo, granada de humo, megáfono o botas ligeras. Cuestan 15 o 20 suministros.

**Juego completo:**

**Recursos:** Suministros (equipo y construcción), Inteligencia (revela misiones y trama), Legitimidad de 0 a 100 (la confianza) y Tiempo (cada acción gasta días).

**Reloj de derrota:** el **Control** enemigo sube cada semana y baja al cortar rutas, proteger pueblos o lograr desmovilizaciones.

| Legitimidad | Efecto |
|---|---|
| 70 o más | La gente señala minas y emboscadas antes de cada misión; llegan guías |
| 30 a 69 | Normal |
| Menos de 30 | Más minas ocultas, menos reclutas, informantes para el enemigo |

**Instalaciones de la base:** enfermería, taller, sala de análisis, escuela de desminado, radio comunitaria y centro de reincorporación (convierte capturados en información o guías).

**Investigación (ejemplos):** detector mejorado, visor nocturno, chaleco ligero, munición de entrenamiento, comunicaciones cifradas, evacuación médica rápida.

## 9. Misiones y escenarios

**Tipos:** rescate **[Beta]**, desminado con tiempo, escolta de caravana humanitaria, defensa de pueblo, captura de objetivo vivo, sabotaje de laboratorio, extracción nocturna y negociación, que puede terminar sin un disparo.

| Bioma | Rasgo táctico |
|---|---|
| Finca cafetera **[Beta]** | Terrazas, cobertura media abundante |
| Selva | Visión corta, emboscadas |
| Páramo | Niebla que cambia cada turno, poca cobertura |
| Río y manglar | Lanchas como plataformas móviles |
| Pueblo | Civiles, tejados, combate casa a casa |
| Mina ilegal | Desniveles grandes, explosivos |

Cada mapa se arma con bloques hechos a mano y combinados al azar, con objetivos y patrullas variables.

## 10. Interfaz y controles **[Beta]**

| Acción | Control |
|---|---|
| Mover soldado, elegir objetivo | Clic izquierdo |
| Cámara | WASD o flechas; Q/E o arrastrar con clic derecho para girar; rueda para zoom |
| Habilidades | 1 a 9, o botones |
| Confirmar / cancelar | Espacio / Esc |
| Cambiar soldado u objetivo | Tab |
| Terminar turno | Retroceso |
| Pausa | Esc |
| Pantalla completa | F11 |

Antes de mover se ve la ruta, los escudos de cobertura del destino, cuántos enemigos quedan a la vista y si quedas expuesto. En el juego completo se añaden mando, reasignación de teclas, tamaño de texto y modos para daltonismo.

**Menús [Beta]:** menú principal con la finca en vivo, pausa, ayuda y opciones (idioma, calidad gráfica, dificultad, velocidad, pantalla, guía y volumen).

**Principios de interfaz [Beta]:** cada habilidad es un icono con su explicación al señalarla; el puntero dice qué pasará antes de hacer clic; liberar, evacuar y desactivar aparecen como botones sobre el propio objeto; una guía de 6 pasos acompaña la primera misión.

## 11. Arte y sonido

**Sensaciones [Beta].** Cada golpe se siente, sin sangre:

- *Tu disparo:* pausa breve al impactar, cuerpo empujado según la dirección del tiro, arma que cae y polvo.
- *Baja o crítico:* cámara al rostro del tirador, a la bala si es de precisión, y caída en cámara lenta.
- *Daño propio:* viñeta roja, cámara lenta, oído embotado, zumbido y latido con poca vida.
- *Compañero caído:* la imagen pierde el color y aparecen su nombre y los turnos para salvarlo.
- *Rendición, jefes y llegada a cada misión:* tomas propias. Todo se puede saltar, reducir o apagar en Opciones.


- **Estilo:** realista estilizado, con luz cálida de amanecer, vegetación densa y materiales con relieve. Nada de low-poly.
- **Modelos:** cuerpos con uniforme de Grab3D y rostros y pelo de MakeHuman, adaptados al esqueleto del juego; árboles escaneados de Poly Haven; fusiles de vinish.dev y Poly Haven; AK, ametralladora, vehículos, palmas y casas con herramientas propias (`tools/`); cajas, canecas, rocas, plantas, muebles y texturas del suelo escaneados, de Poly Haven. Licencias en `CREDITOS.md`.
- **Vista despejada:** copas, troncos y tejado se vuelven translúcidos cuando tapan a los soldados.
- **Código de color:** camuflaje verde y tricolor en el brazo para la escuadra; caqui y pañoleta naranja para el Quebracho; ropa clara y sombrero para civiles.
- **Animación:** captura de movimiento de Microsoft Rocketbox (trote, carrera, caminata, cojera, reposo) y clips de Quaternius (agachado, impactos, lanzar, curar) sobre un esqueleto de 22 huesos. El trote y la carrera se mezclan según la velocidad. Al apuntar, el cuerpo se perfila, la culata va al hombro y las manos agarran el arma por cinemática inversa. Las caídas pasan del clip a un cuerpo físico con articulaciones limitadas: dependen de la dirección del disparo y chocan con las coberturas.
- **Sonido en la beta:** disparos, explosiones, pasos y ambientes grabados, con varias tomas por arma, y cinco temas orquestales o ambientales (sigilo, calma, combate, duelo y final). Todo es CC0 y se monta con `tools/sonido.py`. **En el juego completo:** marimba de chonta, tiple y tambora, con músicos de cada región, y voces con acentos regionales.

## 12. Dificultad

| Nivel | Cambios |
|---|---|
| Recluta **[Beta]** | Escuadra con +10 de puntería y +1 de vida; enemigos con −5 de puntería |
| Soldado (base) **[Beta]** | Lo descrito aquí |
| Veterano **[Beta]** | Enemigos con +1 de vida y +5 de puntería |
| Lancero | Grupos más grandes, un solo guardado |

En la primera misión los enemigos no hacen críticos, salvo en Veterano.

**Victorias de un bot sencillo en Soldado, 40 partidas por misión:** 65 %, 60 %, 58 %, 60 %, 73 % y 48 % (misiones 1 a 6, sin accesorios). Sirve para comparar misiones, no para predecir lo que logrará una persona.

## 13. Técnica

- `scripts/rules.gd`: reglas puras, sin gráficos. Produce una lista de eventos.
- `scripts/missions.gd`: mapas, enemigos y oleadas. `camp.gd`: campaña y guardado. `story.gd`: guion y archivo histórico. `campui.gd`: campamento, diálogos y resultados.
- `scripts/main.gd`: entrada, cámara y reproducción de esos eventos.
- `scripts/kit.gd`: carga de recursos y shaders. `world.gd`, `rig.gd`, `builder.gd`: escenario, personajes y arquitectura.
- `scripts/hud.gd`, `widgets.gd`, `icons.gd`, `opts.gd`, `sfx.gd`: interfaz, preferencias y sonido.
- `assets/i18n/text.csv`: textos en los tres idiomas; la clave es el texto en español. `rules.gd` no traduce: lo hace la interfaz al mostrar.
- `tools/`: esculpe los modelos y genera las texturas de `assets/` (`tools/build.sh`).
- `tests/`: `run.sh` simula las 6 misiones; `camp.gd` juega 200 campañas al azar; `full.gd` juega una misión en la vista real; `cine.gd` y `look.gd` sacan capturas; `load.gd` mide la carga; `i18n.gd` revisa las traducciones.

La separación entre reglas y vista permite balancear con miles de partidas simuladas y, más adelante, guardar y repetir misiones.

**Equipo mínimo estimado, por validar:** tarjeta compatible con Vulkan, 8 GB de RAM.

## 14. Plan de producción

| Etapa | Contenido | Se avanza si… |
|---|---|---|
| **0. Demo** (hecha) | Una misión completa | La rendición y la emboscada resultan divertidas para jugadores externos |
| **1. Beta del Acto I** (actual) | Guardado, 4 clases, ascensos, 6 mapas, 6 misiones | Se puede jugar el Acto I completo |
| **2. Estrategia** | Mapa provincial, base, investigación, legitimidad | Los jugadores repiten campaña |
| **3. Contenido** | 22 misiones, 3 facciones, 4 finales | Campaña terminable de principio a fin |
| **4. Cierre** | Revisión con comunidades, voces, música, balance, accesibilidad | Sin errores graves |

**Riesgos principales:** el tratamiento del tema (se reduce con la revisión externa de la sección 2), la cantidad de contenido (mapas por bloques) y la frustración por el azar (desglose visible y muchas acciones sin dado).

**Modelo:** compra única, sin microtransacciones.
