
package it.marcodev.resources;

import it.marcodev.dto.GetGamesResponse;
import it.marcodev.enums.GameResult;
import it.marcodev.models.Game;
import it.marcodev.models.Player;
import it.marcodev.services.GameService;
import it.marcodev.filters.Auth;
import jakarta.ws.rs.*;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.core.*;

import java.util.ArrayList;

@Path("games")
@Produces(MediaType.APPLICATION_JSON)
public class GameResource {

    private final GameService gameService = GameService.getInstance();

    @Context
    private ContainerRequestContext r;

    @POST
    public Response createGame() {

        Player player = Auth.check(r);

        Game game = gameService.createGame(player);

        if(game == null) {
            return Response.status(Response.Status.CONFLICT)
                    .entity(GameResult.PLAYER_ALREADY_IN_GAME).build();
        }

        return Response.status(Response.Status.CREATED)
                .entity(gameService.toDTO(game)).build();
    }

    @GET
    public Response getGames() {

        ArrayList<GetGamesResponse> games = gameService.getGames();

        return Response.status(Response.Status.OK)
                .entity(games).build();
    }

    @POST
    @Path("/{id}/join")
    public Response joinGame(@PathParam("id") int id) {
        Player player = Auth.check(r);

        GameResult result = gameService.joinGame(id, player);

        return switch (result) {
            case INVALID_PLAYER ->
                    Response.status(Response.Status.BAD_REQUEST)
                    .entity(result).build();
            case GAME_NOT_FOUND ->
                    Response.status(Response.Status.NOT_FOUND)
                    .entity(result).build();
            case GAME_FULL, PLAYER_ALREADY_IN_GAME ->
                    Response.status(Response.Status.CONFLICT)
                    .entity(result).build();
            case SUCCESS -> Response.status(Response.Status.OK)
                    .entity(gameService.toDTO(gameService.getGameById(id))).build();
        };


    }

    // ELIMINA UNA PARTITA
    @DELETE
    @Path("/{id}")
    public Response quitGame(@PathParam("id") int id) {
        Player player = Auth.check(r);

        boolean deleted = gameService.deleteGame(id, player);

        if (!deleted) {
            return Response.status(Response.Status.NOT_FOUND)
                    .entity(GameResult.GAME_NOT_FOUND).build();
        }

        return Response.noContent().build();
    }
}
