' Diccionario del texto predictivo del teclado de AleXuperTV.
' Las palabras van ordenadas de mas a menos comunes. Se pueden escribir sin acentos (pelicula = película).
' Las que empiezan con mayuscula son nombres propios (siempre salen con mayuscula inicial).
function PredictDictionary() as Object
    s = "de la que el en y a los se del las un por con no una su para es al lo como mas pero sus le ya o este si porque esta entre cuando muy sin sobre tambien me hasta hay donde quien desde todo nos durante todos uno les ni contra otros ese eso ante ellos e esto mi antes algunos que unos yo otro otras otra el tanto esa estos mucho quienes nada muchos cual poco ella estar estas algunas algo nosotros "
    s = s + "pelicula peliculas serie series canal canales capitulo capitulos temporada temporadas episodio episodios cine estreno estrenos accion aventura comedia drama terror suspenso romance ciencia ficcion fantasia animacion animada anime caricaturas infantil infantiles documental documentales deportes deporte futbol liga campeonato partido partidos noticias musica concierto conciertos novela novelas telenovela telenovelas realidad reality programa programas "
    s = s + "doblada doblado subtitulada subtitulado latino latina castellano español inglés ingles original completa completo gratis nueva nuevo nuevas nuevos mejor mejores mejores favoritos favorito recientes reciente popular populares clasicos clasico familia familiar niños ninos adultos premium extra plus max "
    s = s + "amor guerra vida muerte casa mundo tiempo noche dia dias hombre mujer rey reina princesa principe dragon dragones heroe heroes villano espacio estrella estrellas galaxia planeta tierra luna sol fuego agua hielo sombra sombras oscuro oscura secreto secretos misterio misterios crimen policia agente detective asesino asesinos zombie zombies vampiro vampiros monstruo monstruos fantasma fantasmas "
    s = s + "regreso volver final fin comienzo origen leyenda leyendas historia historias verdad mentira juego juegos juegos carrera carreras velocidad furioso furiosos rapido rapidos misión mision imposible increible increibles extraordinario maravilla maravillas increible gigante gigantes titan titanes "
    s = s + "cancion canciones rock pop reggaeton salsa cumbia banda bandas cantante vivo vivos directo envivo television tele radio "
    s = s + "Netflix Disney Pixar Marvel Universal Warner Paramount Sony Fox Star Amazon Prime Apple Hulu Peacock Telemundo Univision Televisa Azteca Telefe Caracol Antena Telecinco Cartoon Nickelodeon Discovery Nacional Geographic History Animal Planet Cinemax Cinecanal Golden Premier Studio Universal Space "
    s = s + "ESPN HBO CNN BBC TNT FX AMC TUDN NBA NFL MLB UFC WWE F1 FIFA TyC DAZN beIN Sports Fox Sports Movistar Claro Sky DirecTV Las Estrellas "
    s = s + "Rick Morty Aventura Finn Jake Titan Ataque Eren Mikasa Levi Walking Dead Stratovarius Dragon Ball Goku Vegeta Naruto One Piece Bleach Pokemon Digimon Simpson Simpsons Padre Familia Futurama Batman Superman Spiderman Avengers Avatar Matrix Harry Potter Star Wars Breaking Bad Friends Narcos Lupin Stranger Things Casa Papel Squid Game "
    out = []
    for each w in s.Split(" ")
        if Len(w) > 0 then out.Push(w)
    end for
    return out
end function
