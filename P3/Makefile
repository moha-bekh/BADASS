.PHONY: all clean fclean re prune show

all:
	@docker build -t p3-host-mbekheir _mbekheir-host
	@docker build -t p3-router-mbekheir _mbekheir-router

clean:
	@docker rm -f p3-host-mbekheir p3-router-mbekheir || true

fclean:
	@docker rm -f p3-host-mbekheir p3-router-mbekheir || true
	@docker rmi -f p3-host-mbekheir p3-router-mbekheir || true

prune:
	@docker system prune -af

show:
	@docker ps -a | grep p3- || true
	@docker images | grep p3- || true

re: fclean all