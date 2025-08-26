CREATE OR ALTER PROCEDURE UpdateRelationshipTree
	@ChangeFrowRecordId int
AS
BEGIN
	SET NOCOUNT ON;
	
	--SET TRANSACTION ISOLATION LEVEL READ COMMITTED

	DECLARE @ChangeId uniqueidentifier,
		@ChangeAncestor int,
		@ChangeDescendant int,
		@ChangeOperationType int;

	DECLARE ChangeCursor CURSOR FOR
	SELECT Id, Ancestor, Descendant, OperationType
	FROM Operation op
	WHERE op.FlowRecordId = @ChangeFrowRecordId AND op.IsExecute = 0;

	OPEN ChangeCursor;
	FETCH Next FROM ChangeCursor INTO @ChangeId, @ChangeAncestor, @ChangeDescendant, @ChangeOperationType;

	WHILE @@FETCH_STATUS = 0
	BEGIN
		PRINT @ChangeId;
		PRINT @ChangeAncestor;
		PRINT @ChangeDescendant;
		PRINT @ChangeOperationType;

		IF @ChangeOperationType = 1
		BEGIN
			PRINT CAST(@ChangeOperationType AS VARCHAR(128)) + ' Add';
			
			-- Case 1. Add new relationship
			DECLARE @PreviousTreeLevel int,
				@PreviousRoot int;

			SELECT @PreviousTreeLevel = TreeLevel, @PreviousRoot = Root
			FROM Relationship
			WHERE Descendant = @ChangeAncestor;

			-- If the ancestor is no any tree belongs to it, then create the root node to it
			IF @PreviousRoot IS NULL
			BEGIN
				SET @PreviousTreeLevel = 1;
				SET @PreviousRoot = @ChangeAncestor;

				INSERT INTO Relationship (Ancestor, Descendant, TreeLevel, Root)
				VALUES (NULL, @ChangeAncestor, 1, @ChangeAncestor);
			END;

			INSERT INTO Relationship (Ancestor, Descendant, TreeLevel, Root)
			VALUES (@ChangeAncestor, @ChangeDescendant, @PreviousTreeLevel, @PreviousRoot);

			EXECUTE UpdateRelationshipSubtree_BFS @PreviousRoot, @PreviousTreeLevel, @ChangeDescendant;
		END;
		ELSE
		BEGIN
			PRINT CAST(@ChangeOperationType AS VARCHAR(128)) + ' Delete';

			-- Case 2. Remove the relationship

			-- First find if descendant also has children
			DECLARE @IsDescendantHasChild BIT;
			SELECT CAST (CASE WHEN COUNT(*) > 0 THEN 1 ELSE 0 END AS BIT)
			FROM Relationship
			WHERE Ancestor = @ChangeDescendant;

			IF @IsDescendantHasChild = 0
				-- If no child, directly delete (ChangeAncestor, ChangeDescendant)
				DELETE FROM Relationship
				WHERE Ancestor = @ChangeAncestor AND Descendant = @ChangeDescendant;
			ELSE
			BEGIN
				-- If has child:
				--    a) Set ChangeDescendant as the Root of it's new tree
				--    b) Update the nodes in sub-tree
				UPDATE Relationship
				SET Ancestor = NULL, TreeLevel = 1, Root = @ChangeDescendant
				WHERE Ancestor = @ChangeAncestor AND Descendant = @ChangeDescendant;

				EXECUTE UpdateRelationshipSubtree_BFS @ChangeDescendant, 1, @ChangeDescendant;
			END;
		END;
	FETCH Next FROM ChangeCursor INTO @ChangeId, @ChangeAncestor, @ChangeDescendant, @ChangeOperationType;

	END; -- End of Fetch
	
	CLOSE ChangeCursor;
	DEALLOCATE ChangeCursor;
END;
