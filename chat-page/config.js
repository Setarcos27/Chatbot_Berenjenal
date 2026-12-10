/**
 * Chatbot El Berenjenal — Configuración de la página de chat
 * -----------------------------------------------------------------------------
 * Este archivo hace el mismo papel que la opción "URL del endpoint" del plugin
 * de WordPress: aquí se le dice al widget dónde está el backend Flask.
 *
 * Es el ÚNICO archivo que hay que tocar antes de publicar. Si algún texto no te
 * gusta, también se cambia aquí (no hace falta tocar el JavaScript).
 */
window.chatbotBerenjenal = {

	// ⚠️ CAMBIA ESTO por la URL pública de tu backend en Render, terminada en /chat.
	// Ejemplo: 'https://chatbot-berenjenal.onrender.com/chat'
	// Tiene que ser https:// (una página https no puede llamar a http://).
	endpoint: 'https://chatbot-berenjenal.onrender.com',

	// Primer mensaje que ve quien entra.
	mensajeBienvenida: '¡Hola, mi arma! 🌱 Soy HortensIA, la vecina del Berenjenal. Pregúntame lo que quieras sobre el proyecto, el huerto, el compost, el riego o la permacultura. ¡Anda, no seas tímido y dale al teclado!',

	// Lo que se muestra si el backend no contesta (dormido, caído, sin red…).
	mensajeError: 'Ups… no he podido conectar con el huerto. Inténtalo de nuevo en un momento. 🌱',

	// Etiqueta accesible del indicador de "escribiendo…".
	textoEscribiendo: 'escribiendo…'
};
