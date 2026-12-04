//
//  ListPresenter.swift
//  SwiftVIPER
//
//  Created by 林　翼 on 2018/11/12.
//  Copyright © 2018年 Tsubasa Hayashi. All rights reserved.
//

import Foundation
/// Must not import UIKit

typealias ListPresenterDependencies = (
    interactor: ListInteractor,
    router: ListRouterOutput
)

final class ListPresenter: Presenterable {

    internal var entities: ListEntities
    private weak var view: ListViewInputs?
    let dependencies: ListPresenterDependencies

    init(entities: ListEntities,
         view: ListViewInputs,
         dependencies: ListPresenterDependencies)
    {
        self.view = view
        self.entities = entities
        self.dependencies = dependencies
    }

}

extension ListPresenter: ListViewOutputs {
    func viewDidLoad() {
        view?.configure(entities: entities)
        onReachBottom()
    }

    func onCloseButtonTapped() {
        dependencies.router.dismiss(animated: true)
    }

    func onReachBottom() {
        guard !entities.searchApiState.isFetching,
            entities.searchApiState.hasMorePages else { return }
        entities.searchApiState.isFetching = true
        view?.indicatorView(animate: true)
        dependencies.interactor.fetchSearch(language: entities.entryEntity.language, page: entities.searchApiState.pageCount)
    }
}

extension ListPresenter: ListInteractorOutputs {
    func onSuccessSearch(res: SearchRepositoriesResponse) {
        entities.searchApiState.isFetching = false
        entities.searchApiState.hasMorePages = !res.items.isEmpty
        entities.searchApiState.pageCount += 1
        entities.gitHubRepositories += res.items
        view?.reloadTableView(tableViewDataSource: ListTableViewDataSource(entities: entities, presenter: self))
        view?.indicatorView(animate: false)
    }

    func onErrorSearch(error: Error) {
        // Do not advance the page on failure: retry must request the same page.
        entities.searchApiState.isFetching = false
        view?.indicatorView(animate: false)
        view?.showSearchError(error)
    }
}

extension ListPresenter: ListTableViewDataSourceOutputs {
    func didSelect(_ gitHubRepository: GitHubRepository) {
        dependencies.router.transitionDetail(gitHubRepository: gitHubRepository)
    }
}
