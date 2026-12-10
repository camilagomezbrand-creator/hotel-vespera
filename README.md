# Night Shift: Hotel Vespera 🏨

Juego de Roblox de horror de anomalías (cooperativo, de 1 a 4 jugadores). Trabajas el turno de noche de 11 PM a 6 AM en el Hotel Véspera: atiendes huéspedes, encuentras lo que cambió, lo reportas y lo arreglas antes de que suene la campanada.

Este repositorio tiene el **MVP programado en Luau** con un mapa de bloques de prueba (Lobby + Piso 1). Los modelos 3D finales se agregan después desde la Caja de herramientas o con un modelador.

---

## 1. Instalar las herramientas (una sola vez)

Necesitas 3 programas gratis. Todo esto es en tu computador con Windows.

1. **Roblox Studio**: entra a https://create.roblox.com, inicia sesión y pulsa "Empezar a crear" para descargarlo.
2. **Visual Studio Code** (el editor de código): descárgalo de https://code.visualstudio.com e instálalo con las opciones normales.
3. **La extensión de Rojo** (conecta el código con Studio):
   - Abre VS Code.
   - A la izquierda, pulsa el icono de cuadritos (Extensiones).
   - Busca **Rojo** (la de *evaera*) y pulsa **Instalar**.

## 2. Bajar el código a tu computador

La forma más fácil para recibir las actualizaciones es **GitHub Desktop**:

1. Descarga GitHub Desktop de https://desktop.github.com e inicia sesión con tu cuenta de GitHub.
2. Menú **File > Clone repository**, elige `hotel-vespera` y una carpeta (por ejemplo `Documentos\hotel-vespera`).
3. Cada vez que haya cambios nuevos, pulsa **Fetch origin** y luego **Pull origin**.

(Alternativa rápida: en la página del repositorio pulsa el botón verde **Code > Download ZIP** y descomprímelo. Así tendrás que bajarlo de nuevo cada vez que haya cambios.)

## 3. Abrir el juego en Roblox Studio

1. En VS Code: **Archivo > Abrir carpeta** y elige la carpeta `hotel-vespera`.
2. Abajo a la derecha aparece el botón **Rojo**. Púlsalo (o usa `Ctrl + Shift + P` y escribe `Rojo: Open menu`).
3. La primera vez, el menú te ofrece **instalar Rojo**: acepta.
4. En el mismo menú pulsa **Install Roblox Studio plugin** (solo la primera vez).
5. Pulsa **default.project.json** para empezar a servir el proyecto. Debe decir que está corriendo.
6. Abre **Roblox Studio** y crea un lugar nuevo con la plantilla **Baseplate**.
7. En Studio, pestaña **Plugins > Rojo > Connect**. Verás cómo aparecen las carpetas `Shared`, `Server` y `Client`.
8. Pulsa **Play** (F5). El hotel se construye solo al empezar.

Cada vez que cambies código en VS Code, Studio lo recibe solo mientras Rojo esté conectado.

### Ajustes recomendados en Studio (una vez por lugar)

- **Guardar progreso**: Archivo > Configuración del juego > Seguridad > activa **Habilitar acceso de Studio a los servicios de API**. Sin esto el juego funciona, pero no guarda monedas ni el Archivo entre partidas (y la intro sale cada vez).
- **Luces bonitas**: en el Explorador selecciona **Lighting** y en Propiedades pon **Technology = Future**.
- Guarda el lugar (Archivo > Guardar en Roblox) para no perder la configuración.

## 4. Cómo se juega (para probar)

1. Al entrar ves la intro (se puede saltar).
2. En la pared derecha del lobby está el tablero **📋 Fichar entrada**. Acércate y pulsa **E**. Elige tu rol (si juegas sola, tienes todos).
3. A los 15 segundos empieza el turno: 7 horas de 2 minutos cada una (unos 14 minutos).
4. Busca lo que cambió en el lobby y en el Piso 1 (elevador a la izquierda del lobby).

| Tecla (PC) | Acción |
| --- | --- |
| Q | Reportar lo que está en la mira verde del centro |
| E | Usar cosas: arreglar, café, timbre, elevador, entregar pedidos |
| F | Linterna |
| V | Radio con frases rápidas |
| Tab | Libro de huéspedes |
| C | Termo de café (solo con el pase Cafetera personal) |

En celular todo tiene botón en pantalla.

**Para probar con varios jugadores** en Studio: pestaña **Prueba > Clientes y servidores**, elige 2 jugadores y pulsa **Iniciar**.

## 5. Qué incluye este MVP

- **Turno de noche** de 11 PM a 6 AM con reloj y campanada cada hora.
- **Anomalías** (27 en el Archivo) en 6 categorías: Objeto, Huésped, Luz, Sonido, Espacio e Intruso. Se reportan con la categoría correcta y muchas hay que **arreglarlas antes de la campanada**.
- **El hotel se enoja** en 4 niveles (Molesto, Enojado, Furioso, Despierto): luces que parpadean, temblores, aparece la criatura de las tuberías y, si la Calma llega a 0, se pierde el turno con pago parcial.
- **Captura suave, sin jumpscare**: la pantalla se oscurece, suena la campana y despiertas en recepción mirando las cámaras hasta la siguiente hora.
- **Fantasmas y monstruos que suben con el cargo**: tímidos (Aprendiz), traviesos y la Dama del Elevador (Recepcionista), el que te sigue (Conserje), el maniquí del sastre (Jefe de Turno). **Modo tranquilo** en Opciones quita los que persiguen.
- **Energía y café**: la energía baja durante el turno; con poca energía todo se ve borroso, caminas lento y tienes microsueños. Máquinas de café en el lobby y en el piso (3 s para beber, 2 min de recarga).
- **Huéspedes**: check-in en el mostrador comparando con el libro, pedidos a la habitación (carrito de servicio), quejas de ruido (a veces son anomalías), limpieza y check-out a las 5 AM.
- **Huéspedes anómalos**: no están en el libro, piden la 113 o son impostores con otra foto (solo Recepción ve las fotos).
- **VIP** con tarjeta dorada y pedidos con tiempo corto.
- **Reseñas** de 1 a 5 estrellas al final, que multiplican el sueldo (x1 a x1.5).
- **Roles**: Recepción, Seguridad, Mantenimiento y Limpieza (Limpieza encuentra pistas). Solo = todos los roles.
- **Intro** con cámara dentro del hotel y **carteles** explicativos por todo el hotel.
- **Progresión por cargos** (Aprendiz a Gerente Nocturno) y **Archivo de anomalías** coleccionable con variantes doradas.
- **Tienda** (solo en el lobby): pases Sueldo x2, **Cafetera personal (399 R$)**, VIP y Linterna de lujo; productos Segunda oportunidad y Llaves doradas; **uniformes con habilidades** (con Robux o Llaves doradas).
- **Radio** con frases rápidas (sin chat de texto).

## 6. Dónde cambiar cosas

| Quiero cambiar... | Archivo |
| --- | --- |
| Duración de las horas, calma, energía, sueldo, precios | `src/shared/Config.luau` |
| Agregar o editar anomalías (textos, rareza, categoría) | `src/shared/AnomalyCatalog.luau` |
| Cómo se ve cada anomalía en el hotel | `src/server/AnomalyKinds.luau` |
| Uniformes y sus habilidades | `src/shared/Uniforms.luau` |
| Cargos y XP | `src/shared/Ranks.luau` |
| Roles | `src/shared/Roles.luau` |
| El mapa de bloques, carteles y textos de las paredes | `src/server/HotelBuilder.luau` |
| Sonidos (pon IDs de la Caja de herramientas) | `Config.Sounds` en `src/shared/Config.luau` |

### Cambiar los bloques por modelos de verdad

El hotel se arma con bloques en `HotelBuilder.luau`. Cuando tengas modelos (de la Caja de herramientas o de un modelador), lo importante es que cada objeto que puede cambiar conserve su **etiqueta** `AnomalyPoint` y su atributo `PointType` (por ejemplo `Painting`, `Lamp`, `Door`). Así el sistema sabe dónde poner anomalías. Puedo ayudarte a hacer ese cambio pieza por pieza.

## 7. Antes de publicar

1. En `src/shared/Config.luau` cambia `Config.TestMode = true` por `false` (en modo prueba las compras son gratis en Studio).
2. En el **Creator Dashboard** crea los pases (Sueldo x2, Cafetera personal, VIP, Linterna de lujo) y los productos (Segunda oportunidad, Llaves doradas y cada uniforme de pago). Copia cada ID en `Config.luau` (`GamePasses` y `Products`) y en `Uniforms.luau` (`productId`).
3. Activa el acceso a la API (paso 3) para que guarde el progreso.
4. Prueba un turno completo en un celular.

## 8. Estructura del proyecto

```
src/
  shared/   (ReplicatedStorage.Shared)  datos que usan servidor y jugadores
  server/   (ServerScriptService.Server) reglas del juego
  client/   (StarterPlayerScripts.Client) pantalla, intro, efectos
default.project.json   le dice a Rojo dónde va cada carpeta
```

Pendiente para la fase 2 del GDD: Piso 2 y Sótano, misiones diarias, Sobres de propina, el gato del hotel, ranking semanal, pase de temporada y traducción al inglés y portugués.

## Personajes 3D

El juego usa los personajes 3D si están dentro de **ServerStorage > Personajes** (con su nombre original, por ejemplo `U01_Botones`, `N03_Turista`, `G02_Travieso`). Si falta alguno, ese usa los bloques de antes.

1. Descarga `Hotel-Vespera-Modelos.zip` y descomprímelo.
2. En Studio: **Inicio > Importar 3D**. Elige un `.fbx`. Uniformes (U), huéspedes (N) y entidades (E): rig **R15**. Fantasmas (G) y monstruos (M): modelo normal. Unidad: **Stud**.
3. Arrastra cada modelo importado a **ServerStorage > Personajes**.
4. Clic derecho en la carpeta **Personajes > Guardar en archivo** como `Personajes.rbxmx` y súbelo al chat. Así cada versión nueva del juego ya viene con los personajes (se guarda en `assets/`).

Ajustes en `src/server/Characters.luau`: `yawOffset = 180` si miran hacia atrás, `paletteTextureId` si salen grises.
Modelos que usa: U00–U07 y U10 (uniformes), N02–N07 (huéspedes y VIP), N08 (huésped anómalo), E02 (Dama del Elevador), E03 (Huésped de la 000), G01 (sombra del espejo), G02 (travieso), G03 (seguidor), M01 (tuberías), M02 (maniquí).

## Lobby grande (Plaza Véspera) + Hotel

La experiencia tiene **dos lugares**:
- **Lobby** (`LobbyVespera.rbxlx`, código en `src/lobby`): lugar de inicio, hasta 30 jugadores. Ascensores de grupo (hasta 4) y uno de "Turno solo". Tablero de mejores rachas.
- **Hotel** (`HotelVespera.rbxlx`): el turno. Cada grupo recibe su propio servidor privado (máx. 4).

Publicar (una sola vez):
1. En el Creator Hub > tu experiencia > **Lugares**: el lugar de inicio se renombra **Lobby**. Crea otro lugar llamado **Hotel**.
2. Abre `LobbyVespera.rbxlx` en Studio > Archivo > Publicar en Roblox como... > tu experiencia > lugar **Lobby**.
3. Abre `HotelVespera.rbxlx` > Publicar en Roblox como... > tu experiencia > lugar **Hotel**.
4. En la configuración del lugar Hotel pon **Máximo de jugadores: 4**. En el Lobby: **30**.
5. Activa el acceso a API (Configuración del juego > Seguridad) y prueba desde Roblox (en Studio no se puede viajar entre lugares).

El juego encuentra los lugares por su nombre ("Hotel" y "Lobby"). Si quieres, pon los ids en `Config.Places`.

Rojo: `rojo serve` (hotel) o `rojo serve lobby.project.json` (lobby).
