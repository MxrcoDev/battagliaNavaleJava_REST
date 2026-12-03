
package it.marcodev.resources;

import it.marcodev.models.Game;
import it.marcodev.models.Player;
import it.marcodev.services.GameService;
import it.marcodev.services.PlayerService;
import jakarta.ws.rs.*;
import jakarta.ws.rs.core.*;

import java.util.Map;

@Path("games")
@Produces(MediaType.APPLICATION_JSON)
public class GameResource {

    private final GameService gameService = GameService.getInstance();
    private final PlayerService playerService = PlayerService.getInstance();

    @POST
    public Response createGame(@HeaderParam("Authorization") String authorization) {

        String token = authorization.substring(7).trim();
        Player player = playerService.getPlayerByUuid(token);

        Game newGame = gameService.createGame(player);

        return Response.status(Response.Status.CREATED)
                .entity(newGame)
                .build();
    }

    @GET
    public Response getGames() {

        Map<Integer, Game> games = gameService.getGames();

        return Response.ok(games).build();
    }
}
