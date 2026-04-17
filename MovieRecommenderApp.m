classdef MovieRecommenderApp < matlab.apps.AppBase

    % UI Components
    properties (Access = public)
        UIFigure matlab.ui.Figure
        RecommendButton matlab.ui.control.Button
        SubmitRatingButton matlab.ui.control.Button
        FilterButton matlab.ui.control.Button
        UserIDEditField matlab.ui.control.NumericEditField
        RatingEditField matlab.ui.control.NumericEditField
        FilterRatingEditField matlab.ui.control.NumericEditField
        MovieDropDown matlab.ui.control.DropDown
        OutputTextArea matlab.ui.control.TextArea
        UITable matlab.ui.control.Table
    end

    % Data
    properties (Access = private)
        A
        movie_names
    end

    methods (Access = private)

        % Startup
        function startupFcn(app)

            app.movie_names = {
                'Avengers: Endgame',
                'Titanic',
                'The Dark Knight',
                'Frozen'
            };

            % Initial matrix
            app.A = [
                5 3 0 2;
                4 5 3 0;
                4 0 5 3;
                0 4 2 5
            ];

            app.UITable.Data = app.A;
            app.UITable.ColumnName = app.movie_names;

            app.MovieDropDown.Items = app.movie_names;
        end

        % Recommend Movies
        function RecommendButtonPushed(app, ~)

            user_id = round(app.UserIDEditField.Value);
            app.A = app.A;

            [num_users, num_movies] = size(app.A);

            if user_id < 1 || user_id > num_users
                app.OutputTextArea.Value = {'User not found. Add rating first.'};
                return;
            end

            % Cosine Similarity
            similarity = zeros(num_users);

            for i = 1:num_users
                for j = 1:num_users
                    if i ~= j
                        similarity(i,j) = dot(app.A(i,:), app.A(j,:)) / ...
                            (norm(app.A(i,:)) * norm(app.A(j,:)) + 1e-10);
                    end
                end
            end

            % Predict ratings
            scores = zeros(1, num_movies);

            for m = 1:num_movies
                if app.A(user_id, m) == 0
                    weighted_sum = 0;
                    sim_sum = 0;

                    for u = 1:num_users
                        if app.A(u, m) ~= 0
                            weighted_sum = weighted_sum + similarity(user_id,u) * app.A(u,m);
                            sim_sum = sim_sum + similarity(user_id,u);
                        end
                    end

                    if sim_sum ~= 0
                        scores(m) = weighted_sum / sim_sum;
                    end
                end
            end

            [sorted_scores, idx] = sort(scores, 'descend');

            result = ['--- Recommended Movies (Cosine) ---' newline];

            found = false;

            for i = 1:num_movies
                if app.A(user_id, idx(i)) == 0
                    result = [result app.movie_names{idx(i)} ...
                        ' | Rating: ' num2str(sorted_scores(i),'%.2f') newline];
                    found = true;
                end
            end

            if ~found
                result = [result 'No new movies to recommend' newline];
            end

            % SVD
            [U,S,V] = svd(app.A);
            k = 2;
            A_reduced = U(:,1:k)*S(1:k,1:k)*V(:,1:k)';

            result = [result newline '--- Recommended Movies (SVD) ---' newline];

            svd_scores = A_reduced(user_id,:);
            [sorted_svd, idx_svd] = sort(svd_scores,'descend');

            found = false;

            for i = 1:num_movies
                if app.A(user_id, idx_svd(i)) == 0
                    result = [result app.movie_names{idx_svd(i)} ...
                        ' | Rating: ' num2str(sorted_svd(i),'%.2f') newline];
                    found = true;
                end
            end

            if ~found
                result = [result 'No new movies to recommend'];
            end

            app.OutputTextArea.Value = {result};
        end

        %Submit Rating (with NEW USER support)
        function SubmitRatingButtonPushed(app, ~)

            user_id = round(app.UserIDEditField.Value);
            movie_name = app.MovieDropDown.Value;
            rating = round(app.RatingEditField.Value);

            movie_index = find(strcmp(app.movie_names, movie_name));

            if rating < 1 || rating > 5
                app.OutputTextArea.Value = {'Enter rating between 1 and 5'};
                return;
            end

            [num_users, num_movies] = size(app.A);

            %  Add new user if needed
            if user_id > num_users
                new_rows = zeros(user_id - num_users, num_movies);
                app.A = [app.A; new_rows];
            end

            % Update rating
            app.A(user_id, movie_index) = rating;

            % Update table
            app.UITable.Data = app.A;

            msg = ['User ' num2str(user_id) ' rated "' movie_name ...
                   '" as ' num2str(rating)];

            app.OutputTextArea.Value = {msg};
        end

        % Filter by Rating
        function FilterButtonPushed(app, ~)

            rating_filter = round(app.FilterRatingEditField.Value);
            app.A = app.A;
            movies = app.movie_names;

            user_id = round(app.UserIDEditField.Value);

            if user_id > size(app.A,1)
                app.OutputTextArea.Value = {'User not found'};
                return;
            end

            result = ['--- Movies with Rating ' num2str(rating_filter) ' ---' newline];

            found = false;

            for m = 1:length(movies)
                if app.A(user_id, m) == rating_filter
                    result = [result movies{m} newline];
                    found = true;
                end
            end

            if ~found
                result = [result 'No movies found'];
            end

            app.OutputTextArea.Value = {result};
        end
    end

    methods (Access = private)

        % UI
        function createComponents(app)

            app.UIFigure = uifigure('Position',[100 100 850 450], ...
                                   'Name','🎬 Movie Recommendation System');

            % User ID
            app.UserIDEditField = uieditfield(app.UIFigure, 'numeric');
            app.UserIDEditField.Position = [50 400 100 30];
            app.UserIDEditField.Value = 1;

            % Recommend Button
            app.RecommendButton = uibutton(app.UIFigure, 'push');
            app.RecommendButton.Position = [170 400 160 30];
            app.RecommendButton.Text = 'Recommend Movies';
            app.RecommendButton.ButtonPushedFcn = ...
                @(btn,event) RecommendButtonPushed(app);

            % Output
            app.OutputTextArea = uitextarea(app.UIFigure);
            app.OutputTextArea.Position = [50 100 350 280];

            % Table
            app.UITable = uitable(app.UIFigure);
            app.UITable.Position = [430 100 350 280];

            % Dropdown
            app.MovieDropDown = uidropdown(app.UIFigure);
            app.MovieDropDown.Position = [50 40 200 30];

            % Rating input
            app.RatingEditField = uieditfield(app.UIFigure, 'numeric');
            app.RatingEditField.Position = [270 40 80 30];
            app.RatingEditField.Limits = [1 5];

            % Submit rating
            app.SubmitRatingButton = uibutton(app.UIFigure, 'push');
            app.SubmitRatingButton.Position = [370 40 150 30];
            app.SubmitRatingButton.Text = 'Submit Rating';
            app.SubmitRatingButton.ButtonPushedFcn = ...
                @(btn,event) SubmitRatingButtonPushed(app);

            % Filter rating input
            app.FilterRatingEditField = uieditfield(app.UIFigure, 'numeric');
            app.FilterRatingEditField.Position = [550 40 80 30];
            app.FilterRatingEditField.Limits = [1 5];
            app.FilterRatingEditField.Value = 5;

            % Filter button
            app.FilterButton = uibutton(app.UIFigure, 'push');
            app.FilterButton.Position = [650 40 150 30];
            app.FilterButton.Text = 'Find by Rating';
            app.FilterButton.ButtonPushedFcn = ...
                @(btn,event) FilterButtonPushed(app);

        end
    end

    methods (Access = public)

        % Constructor
        function app = MovieRecommenderApp
            createComponents(app)
            startupFcn(app)
        end
    end
end