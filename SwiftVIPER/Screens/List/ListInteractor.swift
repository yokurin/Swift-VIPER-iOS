//
//  ListInteractor.swift
//  SwiftVIPER
//
//  Created by 林　翼 on 2018/11/12.
//  Copyright © 2018年 Tsubasa Hayashi. All rights reserved.
//

import Foundation

protocol ListInteractorOutputs: AnyObject {
    func onSuccessSearch(res: SearchRepositoriesResponse)
    func onErrorSearch(error: Error)
}

final class ListInteractor: Interactorable {

    weak var presenter: ListInteractorOutputs?
    private let api: GitHubSearching

    init(api: GitHubSearching = GitHubApi()) {
        self.api = api
    }

    func fetchSearch(language: String, page: Int) {
        let request = GitHubApi.SearchLanguageRequest(language: language, page: page)
        api.search(with: request, onSuccess: { [weak self] res in
            // URLSession completes on a background queue. Keep presenter state and
            // the table's data source on the same queue as UIKit callbacks.
            DispatchQueue.main.async { [weak self] in
                self?.presenter?.onSuccessSearch(res: res)
            }
        }) { [weak self] error in
            DispatchQueue.main.async { [weak self] in
                self?.presenter?.onErrorSearch(error: error)
            }
        }
    }
}
