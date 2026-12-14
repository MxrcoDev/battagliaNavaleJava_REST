package it.marcodev.resources;

import java.util.ArrayList;

import it.marcodev.dto.requestDTO.CreateHitRequest;
import it.marcodev.dto.requestDTO.CreateShipPlacementRequest;
import it.marcodev.dto.responseDTO.GetGamesResponse;
import it.marcodev.enums.GameResult;
import it.marcodev.enums.GameStatus;
import it.marcodev.enums.gameManagerEnums.PlacementResult;
import it.marcodev.enums.gameManagerEnums.ShotResult;
import it.marcodev.filters.Auth;
import it.marcodev.models.Game;
import it.marcodev.models.Hit;
import it.marcodev.models.Player;
import it.marcodev.models.Ship;
import it.marcodev.services.GameService;
import jakarta.ws.rs.Consumes;
import jakarta.ws.rs.DELETE;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.POST;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.PathParam;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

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

    //ottiene le informazioni principali della partita
    //se finita il secondo player chiude in sicurezza la partita
    @GET
    @Path("/{gameId}")
    public Response getSituationGame(@PathParam("gameId") int gameId)
    {
        Player player = Auth.check(r);
        Game game = gameService.getGameById(gameId);

        if(game == null)
            return Response.status(Response.Status.NOT_FOUND)
                           .entity(GameResult.GAME_NOT_FOUND).build();

        if(!gameService.inGame(game, player))
            return Response.status(Response.Status.FORBIDDEN)
                           .entity(PlacementResult.ACCESS_FORBIDDEN).build();

        if (game.getStatus() != GameStatus.IN_PROGRESS)
        {
            GameStatus currentStatus = game.getStatus();
            Response response = Response.status(Response.Status.OK)
                                        .entity(currentStatus.toString()).build();

            if (currentStatus == GameStatus.FINISHED) {
                if (game.bothPlayerFinished(player.getUuid())) {
                    gameService.removeFinishedGame(game);
                }
            }

            return response;
        }

        return Response.status(Response.Status.OK)
                       .entity(gameService.boardToDTO(game.getGameManager(), player.getUuid())).build();
    }

    //permette di posizionare le navi
    @POST
    @Path("/{gameId}/ships")
    @Consumes(MediaType.APPLICATION_JSON)
    public Response addShipsToBoard(@PathParam("gameId") int gameId, CreateShipPlacementRequest shipsDTO)
    {
        Player player = Auth.check(r);
        Game game = gameService.getGameById(gameId);

        if(game == null)
            return Response.status(Response.Status.NOT_FOUND)
                           .entity(GameResult.GAME_NOT_FOUND).build();

        if(shipsDTO == null)
            return Response.status(Response.Status.BAD_REQUEST)
                           .entity(PlacementResult.INVALID_STATE).build();

        if(!gameService.inGame(game, player))
            return Response.status(Response.Status.FORBIDDEN)
                           .entity(PlacementResult.ACCESS_FORBIDDEN).build();

        if(game.getStatus() != GameStatus.READY)
            return Response.status(Response.Status.CONFLICT)
                           .entity(PlacementResult.INVALID_STATE).build();

        Ship[] ships = gameService.requestToShips(shipsDTO);
        
        PlacementResult result = game.getGameManager().placeShips(player.getUuid(), ships);

        if(result == PlacementResult.SHIPS_PLACED)
            game.startIfReady();

        return switch(result)
        {
            case ACCESS_FORBIDDEN, SHIPS_ALREADY_PLACED, INVALID_STATE ->
                Response.status(Response.Status.FORBIDDEN)
                        .entity(result).build();

            case SHIPS_PLACED ->
                Response.status(Response.Status.CREATED)
                        .entity(PlacementResult.SHIPS_PLACED).build();

        };
    }

    //inserimento del colpo
    @POST
    @Path("/{gameId}/shots")
    @Consumes(MediaType.APPLICATION_JSON)
    public Response shootShip(@PathParam("gameId") int gameId, CreateHitRequest hitRequest)
    {

        Player player = Auth.check(r);
        Game game = gameService.getGameById(gameId);

        if(game == null)
            return Response.status(Response.Status.NOT_FOUND)
                           .entity(GameResult.GAME_NOT_FOUND).build();

        if(!gameService.inGame(game, player))
            return Response.status(Response.Status.FORBIDDEN)
                           .entity(PlacementResult.ACCESS_FORBIDDEN).build();

        if(hitRequest == null)
            return Response.status(Response.Status.BAD_REQUEST)
                           .entity(ShotResult.INVALID_STATE).build();

        Hit hit = new Hit(hitRequest.getX(), hitRequest.getY());

        if(game.getStatus() != GameStatus.IN_PROGRESS)
            return Response.status(Response.Status.CONFLICT)
                           .entity(ShotResult.INVALID_STATE).build();

        ShotResult result = game.getGameManager().shoot(player.getUuid(), hit);

        return switch(result)
        {
            case ACCESS_FORBIDDEN ->
                Response.status(Response.Status.FORBIDDEN)
                        .entity(result).build();

            case INVALID_STATE, SHOT_OUT_OF_GRID, SHOT_ALREADY_FIRED -> 
                Response.status(Response.Status.BAD_REQUEST)
                       .entity(result).build();
            
            case NOT_YOUR_TURN ->
                Response.status(Response.Status.FORBIDDEN)
                        .entity(result).build();

            case GAME_FINISHED -> {

                String winner = game.getGameManager().getWinnerUuid();

                if (player.getUuid().equals(winner))
                    game.endGame(player);
                
                yield Response.status(Response.Status.OK)
                        .entity(result).build();

            }
            
            case ACCEPTABLE_SHOT ->
                Response.status(Response.Status.OK)
                        .entity(gameService.hitToDTO(game, hit)).build();
        };
    }  
}