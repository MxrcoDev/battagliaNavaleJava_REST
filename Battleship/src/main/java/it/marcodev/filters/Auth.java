package it.marcodev.filters;

import it.marcodev.models.Player;
import it.marcodev.services.PlayerService;

import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.container.ContainerRequestFilter;
import jakarta.ws.rs.core.*;
import jakarta.ws.rs.ext.Provider;

import java.io.IOException;

@Provider
public class Auth implements ContainerRequestFilter {

    private final PlayerService playerService = PlayerService.getInstance();

    @Override
    public void filter(ContainerRequestContext requestContext) throws IOException {

        // Permettiamo la registrazione senza autenticazione
        if (requestContext.getUriInfo().getPath().equals("players")
                && requestContext.getMethod().equals("POST")) {
            return;
        }

        // Recuperiamo l'header Authorization
        String authorization = requestContext.getHeaderString("Authorization");

        if (authorization == null || !authorization.regionMatches(true, 0, "Bearer ", 0, 7)) {
            requestContext.abortWith(
                    Response.status(Response.Status.UNAUTHORIZED)
                            .entity("Missing or invalid authorization token")
                            .type(MediaType.TEXT_PLAIN)
                            .build()
            );
            return;
        }

        // Estraiamo il token
        String token = authorization.substring(7).trim();

        // Cerchiamo il giocatore
        Player player = playerService.getPlayerByUuid(token);

        if (player == null) {
            requestContext.abortWith(
                    Response.status(Response.Status.UNAUTHORIZED)
                            .entity("Invalid token")
                            .type(MediaType.TEXT_PLAIN)
                            .build()
            );
            return;
        }

        requestContext.setProperty("authenticatedPlayer", player);
    }

    public static Player check(ContainerRequestContext requestContext) {
        return (Player) requestContext.getProperty("authenticatedPlayer");
    }
}