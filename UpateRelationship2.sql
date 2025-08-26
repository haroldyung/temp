CREATE OR ALTER PROCEDURE UpdateRelationshipSubtree_BFS
	@Root int,
	@PreviousTreeLevel int,
	@Ancestor int
AS
BEGIN
	SET NOCOUNT ON;

	DECLARE @NextDescendant int,
		@CurrentTreeLevel int;

	SET @CurrentTreeLevel = @PreviousTreeLevel + 1;

	-- For BFS, it first update the nodes' TreeLevel and Root in this level
	UPDATE Relationship
	SET TreeLevel = @CurrentTreeLevel, Root = @Root
	WHERE Ancestor = @Ancestor;

	-- LOCAL is important for recursively call stored procedure
	-- Otherwise, it will be running into "Cursor already exists" errors.
	DECLARE DescendantsCursor CURSOR LOCAL FOR
	SELECT Descendant
	FROM Relationship
	WHERE Ancestor = @Ancestor;

	OPEN DescendantsCursor;
	FETCH Next FROM DescendantsCursor INTO @NextDescendant;

	WHILE @@FETCH_STATUS = 0
	BEGIN
		PRINT @NextDescendant;
		-- Then it will rescrively to update the children subtree
		EXECUTE UpdateRelationshipSubtree_BFS @Root, @CurrentTreeLevel, @NextDescendant;
	FETCH Next FROM DescendantsCursor INTO @NextDescendant;

	END; -- End of Fetch
	
	CLOSE DescendantsCursor;
	DEALLOCATE DescendantsCursor;
END;
